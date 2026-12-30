import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  OnApplicationBootstrap,
  OnApplicationShutdown,
} from '@nestjs/common';
import {
  Device,
  MissedRule,
  OrderKind,
  OrderStatus,
  Prisma,
  PrepaidKind,
  TicketStatus,
} from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { localDay } from '../common/local-day';
import { PrismaService } from '../prisma/prisma.service';
import { daysBefore, dayOf } from '../stock/fifo-days';
import {
  CustomerDto,
  CustomerPaymentDto,
  CustomerUpdateDto,
  OrderCreateDto,
  OrderEndDto,
  OrderPauseDto,
  OrderUpdateDto,
} from './dto/orders.dto';
import { isDue, type Schedule } from './schedule';
import { TICKET_DAYS_AHEAD, TicketsService } from './tickets.service';

/** How far ahead the back office looks for a customer's next pickup. */
const NEXT_PICKUP_DAYS = 62;

/** Days in a weekday bit set. */
const dayCount = (bits: number) => {
  let n = 0;
  for (let b = bits; b; b >>= 1) n += b & 1;
  return n;
};

/** Where a customer's orders stand, for the back office list (M28). */
export interface OrderFacts {
  /** The days of the active standing orders, Monday = 1 ... Sunday = 64. */
  standingWeekdays: number;
  /** ACTIVE: an order runs; PAUSED: all are paused; NONE: no open order. */
  orderState: 'ACTIVE' | 'PAUSED' | 'NONE';
  pausedUntil: string | null;
  nextPickup: { date: string; time: string } | null;
  /** What a week of the active standing orders comes to. */
  weeklyCents: number;
}

const NO_ORDERS: OrderFacts = {
  standingWeekdays: 0,
  orderState: 'NONE',
  pausedUntil: null,
  nextPickup: null,
  weeklyCents: 0,
};

const FACTS_INCLUDE = {
  skips: true,
  lines: { include: { variant: { select: { priceCents: true } } } },
} satisfies Prisma.CustomerOrderInclude;

type FactsRow = Prisma.CustomerOrderGetPayload<{
  include: typeof FACTS_INCLUDE;
}>;

/**
 * Folds one customer's open orders into [OrderFacts]. [doneToday] holds
 * the orders whose ticket for [today] was already picked up or missed, so
 * the next pickup moves on to the next day.
 */
export function orderFacts(
  orders: readonly FactsRow[],
  today: string,
  doneToday: ReadonlySet<string>,
): OrderFacts {
  if (orders.length === 0) return NO_ORDERS;
  let weekdays = 0;
  let weekly = 0;
  let active = false;
  let paused = false;
  let pausedUntil: string | null = null;
  let next: { date: string; time: string } | null = null;
  for (const o of orders) {
    if (o.status === OrderStatus.ENDED) continue;
    const perDay = o.lines.reduce(
      (a, l) => a + l.quantity * l.variant.priceCents,
      0,
    );
    if (o.status === OrderStatus.ACTIVE) {
      active = true;
      if (o.kind === OrderKind.STANDING) {
        weekdays |= o.weekdays;
        weekly += perDay * dayCount(o.weekdays);
      }
    } else {
      paused = true;
      const until = o.pausedUntil ? dayOf(o.pausedUntil) : null;
      if (until && (!pausedUntil || until > pausedUntil)) pausedUntil = until;
    }
    const schedule: Schedule = {
      kind: o.kind,
      weekdays: o.weekdays,
      startDate: dayOf(o.startDate),
      endDate: o.endDate ? dayOf(o.endDate) : null,
      status: o.status,
      pausedFrom: o.pausedFrom ? dayOf(o.pausedFrom) : null,
      pausedUntil: o.pausedUntil ? dayOf(o.pausedUntil) : null,
      skips: o.skips.map((k) => dayOf(k.date)),
    };
    for (let i = 0; i <= NEXT_PICKUP_DAYS; i++) {
      if (i === 0 && doneToday.has(o.id)) continue;
      const day = daysBefore(today, -i);
      if (next && day > next.date) break;
      if (!isDue(schedule, day)) continue;
      if (
        !next ||
        day < next.date ||
        (day === next.date && o.pickupTime < next.time)
      ) {
        next = { date: day, time: o.pickupTime };
      }
      break;
    }
  }
  return {
    standingWeekdays: weekdays,
    orderState: active ? 'ACTIVE' : paused ? 'PAUSED' : 'NONE',
    pausedUntil: active ? null : pausedUntil,
    nextPickup: next,
    weeklyCents: weekly,
  };
}

type Tx = Prisma.TransactionClient;

/** A till's record (M33): its sync transaction and the tickets it made. */
export interface Within {
  tx: Tx;
  tillTickets: Readonly<Record<string, string>>;
}

const HOUR_MS = 3_600_000;
const NIGHTLY_HOUR = 3;
const asDate = (day: string) => new Date(`${day}T00:00:00Z`);

const notFound = (what: string) =>
  new NotFoundException({ code: 'NOT_FOUND', message: `${what} not found` });
const invalid = (message: string) =>
  new BadRequestException({ code: 'VALIDATION_FAILED', message });

const ORDER_INCLUDE = {
  customer: { select: { name: true } },
  lines: {
    orderBy: { variantId: 'asc' },
    include: {
      variant: { select: { name: true, product: { select: { name: true } } } },
    },
  },
  skips: { orderBy: { date: 'asc' } },
} satisfies Prisma.CustomerOrderInclude;

type OrderRow = Prisma.CustomerOrderGetPayload<{
  include: typeof ORDER_INCLUDE;
}>;

const TICKET_INCLUDE = {
  customer: { select: { name: true, phone: true } },
  lines: { orderBy: { lineNo: 'asc' } },
} satisfies Prisma.OrderTicketInclude;

type TicketRow = Prisma.OrderTicketGetPayload<{
  include: typeof TICKET_INCLUDE;
}>;

function formatOrder(o: OrderRow) {
  return {
    id: o.id,
    customerId: o.customerId,
    customerName: o.customer.name,
    branchId: o.branchId,
    kind: o.kind,
    weekdays: o.weekdays,
    startDate: dayOf(o.startDate),
    endDate: o.endDate ? dayOf(o.endDate) : null,
    pickupTime: o.pickupTime,
    missedRule: o.missedRule,
    status: o.status,
    pausedFrom: o.pausedFrom ? dayOf(o.pausedFrom) : null,
    pausedUntil: o.pausedUntil ? dayOf(o.pausedUntil) : null,
    note: o.note,
    lines: o.lines.map((l) => ({
      variantId: l.variantId,
      productName: l.variant.product.name,
      variantName: l.variant.name,
      quantity: l.quantity,
    })),
    skips: o.skips.map((s) => dayOf(s.date)),
  };
}

export function formatTicket(t: TicketRow, balanceCents: number) {
  return {
    id: t.id,
    orderId: t.orderId,
    branchId: t.branchId,
    customerId: t.customerId,
    customerName: t.customer.name,
    customerPhone: t.customer.phone,
    balanceCents,
    dueDate: dayOf(t.dueDate),
    pickupTime: t.pickupTime,
    status: t.status,
    totalCents: t.totalCents,
    saleId: t.saleId,
    lines: t.lines.map((l) => ({
      lineNo: l.lineNo,
      variantId: l.variantId,
      productName: l.productName,
      variantName: l.variantName,
      quantity: l.quantity,
      unitPriceCents: l.unitPriceCents,
      ivaRateId: l.ivaRateId,
      ivaBp: l.ivaBp,
      iepsRateId: l.iepsRateId,
      iepsBp: l.iepsBp,
    })),
  };
}

/** Letters folded for customer search, one for one. */
const ACCENTED = 'áàäâéèëêíìïîóòöôúùüûñ';
const PLAIN = 'aaaaeeeeiiiioooouuuun';

/** Customers, orders and their tickets (M6 brief 4). */
@Injectable()
export class OrdersService
  implements OnApplicationBootstrap, OnApplicationShutdown
{
  private timer: NodeJS.Timeout | null = null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    private readonly tickets: TicketsService,
  ) {}

  onApplicationBootstrap() {
    if (process.env.NODE_ENV === 'test') return;
    // Hourly tick; the nightly work runs once, at 03:00.
    this.timer = setInterval(() => void this.tick(), HOUR_MS);
    this.timer.unref();
  }

  onApplicationShutdown() {
    if (this.timer) clearInterval(this.timer);
  }

  private async tick() {
    if (this.clock.now().getHours() === NIGHTLY_HOUR) await this.runNightly();
  }

  private scope(user: AuthenticatedUser): string[] | null {
    return user.permissions.includes('reports.all') ? null : user.branchIds;
  }

  private assertBranch(user: AuthenticatedUser, branchId: string) {
    const scope = this.scope(user);
    if (scope && !scope.includes(branchId)) {
      throw new ForbiddenException({
        code: 'PERMISSION_DENIED',
        message: 'You cannot manage orders of this branch',
      });
    }
  }

  private audit(
    tx: Tx,
    user: AuthenticatedUser,
    action: string,
    entityType: string,
    entityId: string,
    data: Prisma.InputJsonValue,
    branchId: string | null = null,
  ) {
    return tx.auditLog.create({
      data: {
        id: uuidv7(),
        occurredAt: this.clock.now(),
        action,
        branchId,
        actorStaffId: user.staffId,
        deviceId: user.deviceId,
        entityType,
        entityId,
        data,
      },
    });
  }

  async balances(customerIds: string[]): Promise<Map<string, number>> {
    const rows = await this.prisma.prepaidEntry.groupBy({
      by: ['customerId'],
      where: { customerId: { in: customerIds } },
      _sum: { amountCents: true },
      orderBy: { customerId: 'asc' },
    });
    return new Map(
      rows.map((r) => [r.customerId, r._sum?.amountCents ?? 0] as const),
    );
  }

  private formatCustomer(
    c: Prisma.CustomerGetPayload<object>,
    balanceCents: number,
  ) {
    return {
      id: c.id,
      name: c.name,
      phone: c.phone,
      rfc: c.rfc,
      notes: c.notes,
      isActive: c.isActive,
      balanceCents,
    };
  }

  // ── Customers ─────────────────────────────────────────────────────────

  async listCustomers(q?: string) {
    const text = q?.trim();
    // Accents and case don't matter: "perez" finds "Peréz", so a cashier
    // finds the customer instead of creating them twice.
    const ids = text
      ? (
          await this.prisma.$queryRaw<{ id: string }[]>`
            SELECT id FROM customer
            WHERE translate(lower(name), ${ACCENTED}, ${PLAIN})
                    LIKE '%' || translate(lower(${text}), ${ACCENTED}, ${PLAIN}) || '%'
               OR (${text.replace(/\s/g, '')} <> ''
                   AND replace(coalesce(phone, ''), ' ', '')
                     LIKE '%' || ${text.replace(/\s/g, '')} || '%')
            LIMIT 100`
        ).map((r) => r.id)
      : null;
    const rows = await this.prisma.customer.findMany({
      where: ids ? { id: { in: ids } } : {},
      orderBy: { name: 'asc' },
      take: 100,
    });
    const customerIds = rows.map((c) => c.id);
    const [balances, facts] = await Promise.all([
      this.balances(customerIds),
      this.factsFor(customerIds),
    ]);
    return {
      items: rows.map((c) => ({
        ...this.formatCustomer(c, balances.get(c.id) ?? 0),
        ...(facts.get(c.id) ?? NO_ORDERS),
      })),
    };
  }

  /** The business's day: the first branch's time zone. */
  private async businessToday(): Promise<string> {
    const branch = await this.prisma.branch.findFirst({
      orderBy: { createdAt: 'asc' },
      select: { timezone: true },
    });
    return localDay(
      this.clock.now(),
      branch?.timezone ?? 'America/Mexico_City',
    );
  }

  private async factsFor(customerIds: string[]) {
    const today = await this.businessToday();
    const [orders, done] = await Promise.all([
      this.prisma.customerOrder.findMany({
        where: {
          customerId: { in: customerIds },
          status: { not: OrderStatus.ENDED },
        },
        include: FACTS_INCLUDE,
      }),
      this.prisma.orderTicket.findMany({
        where: {
          customerId: { in: customerIds },
          dueDate: asDate(today),
          status: { in: [TicketStatus.PICKED_UP, TicketStatus.MISSED] },
        },
        select: { orderId: true },
      }),
    ]);
    const doneToday = new Set(done.map((t) => t.orderId));
    const byCustomer = new Map<string, FactsRow[]>();
    for (const o of orders) {
      byCustomer.set(o.customerId, [
        ...(byCustomer.get(o.customerId) ?? []),
        o,
      ]);
    }
    return new Map(
      [...byCustomer].map(([id, os]) => [id, orderFacts(os, today, doneToday)]),
    );
  }

  /**
   * The figures over the back office's Pedidos (M28): customers, what they
   * owe the business, the standing orders and today's pickups.
   */
  async customersSummary() {
    const today = await this.businessToday();
    const [customers, sums, standing, tickets] = await Promise.all([
      this.prisma.customer.count({ where: { isActive: true } }),
      this.prisma.prepaidEntry.groupBy({
        by: ['customerId'],
        _sum: { amountCents: true },
        orderBy: { customerId: 'asc' },
      }),
      this.prisma.customerOrder.findMany({
        where: { status: OrderStatus.ACTIVE, kind: OrderKind.STANDING },
        include: FACTS_INCLUDE,
      }),
      this.prisma.orderTicket.groupBy({
        by: ['status'],
        where: {
          dueDate: asDate(today),
          status: { not: TicketStatus.SKIPPED },
        },
        _count: { _all: true },
        orderBy: { status: 'asc' },
      }),
    ]);
    const owing = sums
      .map((r) => r._sum?.amountCents ?? 0)
      .filter((cents) => cents < 0);
    const count = (s: TicketStatus) =>
      tickets.find((t) => t.status === s)?._count?._all ?? 0;
    return {
      today,
      customers,
      owingCustomers: owing.length,
      owedCents: -owing.reduce((a, b) => a + b, 0),
      standingCustomers: new Set(standing.map((o) => o.customerId)).size,
      weeklyCents: standing.reduce(
        (a, o) =>
          a +
          dayCount(o.weekdays) *
            o.lines.reduce((x, l) => x + l.quantity * l.variant.priceCents, 0),
        0,
      ),
      todayOrders:
        count(TicketStatus.PENDING) +
        count(TicketStatus.PICKED_UP) +
        count(TicketStatus.MISSED),
      todayPickedUp: count(TicketStatus.PICKED_UP),
    };
  }

  /**
   * A payment taken in the back office (M28): a transfer, a card, or cash
   * handed over outside a till. It isn't in any shift's cash.
   */
  async addPayment(
    user: AuthenticatedUser,
    customerId: string,
    dto: CustomerPaymentDto,
  ) {
    const c = await this.prisma.customer.findUnique({
      where: { id: customerId },
    });
    if (!c) throw notFound('Customer');
    const id = uuidv7();
    await this.prisma.$transaction(async (tx) => {
      await tx.prepaidEntry.create({
        data: {
          id,
          customerId,
          kind: PrepaidKind.PAYMENT,
          amountCents: dto.amountCents,
          staffId: user.staffId,
          method: dto.method,
          note: dto.note?.trim() || null,
          occurredAt: this.clock.now(),
        },
      });
      await this.audit(tx, user, 'customer.payment', 'customer', customerId, {
        entryId: id,
        amountCents: dto.amountCents,
        method: dto.method,
      });
    });
    return this.getCustomer(customerId);
  }

  private async withUniquePhone<T>(fn: () => Promise<T>): Promise<T> {
    try {
      return await fn();
    } catch (e) {
      if (
        e instanceof Prisma.PrismaClientKnownRequestError &&
        e.code === 'P2002'
      ) {
        throw new ConflictException({
          code: 'CONFLICT',
          message: 'That phone is already used by another customer',
          details: { field: 'phone' },
        });
      }
      throw e;
    }
  }

  async createCustomer(user: AuthenticatedUser, dto: CustomerDto) {
    const id = uuidv7();
    const c = await this.withUniquePhone(() =>
      this.prisma.$transaction((tx) =>
        this.createCustomerIn(tx, user, id, dto),
      ),
    );
    return this.formatCustomer(c, 0);
  }

  /**
   * A phone another customer already has, from a till that saved offline
   * (M33): the customer is kept without it and the number goes to the
   * notes, so the order that follows still finds its customer.
   */
  private async freePhone(
    tx: Tx,
    id: string,
    phone: string | null | undefined,
    notes: string | null | undefined,
  ): Promise<{
    phone: string | null | undefined;
    notes: string | null | undefined;
  }> {
    if (!phone) return { phone, notes };
    const other = await tx.customer.findFirst({
      where: { phone, id: { not: id } },
    });
    if (!other) return { phone, notes };
    const line = `Tel. ${phone} (ya lo tiene ${other.name})`;
    return {
      phone: null,
      notes: (notes ? `${notes}\n${line}` : line).slice(0, 500),
    };
  }

  /** Writes a new customer in [tx]; a till passes its own id (M33). */
  async createCustomerIn(
    tx: Tx,
    user: AuthenticatedUser,
    id: string,
    dto: CustomerDto,
    keepTakenPhone = true,
  ) {
    let phone = dto.phone?.replace(/\s/g, '') ?? null;
    let notes = dto.notes ?? null;
    if (!keepTakenPhone) {
      const free = await this.freePhone(tx, id, phone, notes);
      phone = free.phone ?? null;
      notes = free.notes ?? null;
    }
    const row = await tx.customer.create({
      data: {
        id,
        name: dto.name.trim(),
        phone,
        rfc: dto.rfc ?? null,
        notes,
      },
    });
    await this.audit(tx, user, 'customer.created', 'customer', id, {
      name: row.name,
    });
    return row;
  }

  async updateCustomer(
    user: AuthenticatedUser,
    id: string,
    dto: CustomerUpdateDto,
  ) {
    const c = await this.withUniquePhone(() =>
      this.prisma.$transaction((tx) =>
        this.updateCustomerIn(tx, user, id, dto),
      ),
    );
    return this.formatCustomer(c, (await this.balances([id])).get(id) ?? 0);
  }

  /** Changes a customer in [tx] (the back office, or a till's record). */
  async updateCustomerIn(
    tx: Tx,
    user: AuthenticatedUser,
    id: string,
    dto: CustomerUpdateDto,
    keepTakenPhone = true,
  ) {
    const before = await tx.customer.findUnique({ where: { id } });
    if (!before) throw notFound('Customer');
    let phone =
      dto.phone === undefined
        ? undefined
        : (dto.phone?.replace(/\s/g, '') ?? null);
    let notes = dto.notes;
    if (!keepTakenPhone) {
      const free = await this.freePhone(
        tx,
        id,
        phone,
        notes === undefined ? before.notes : notes,
      );
      if (free.phone !== phone) {
        phone = free.phone;
        notes = free.notes;
      }
    }
    const row = await tx.customer.update({
      where: { id },
      data: {
        name: dto.name?.trim(),
        phone,
        rfc: dto.rfc,
        notes,
        isActive: dto.isActive,
      },
    });
    await this.audit(tx, user, 'customer.updated', 'customer', id, {
      fields: Object.keys(dto),
    });
    return row;
  }

  /** A customer with balance, orders and the last entries of the ledger. */
  async getCustomer(id: string) {
    const c = await this.prisma.customer.findUnique({ where: { id } });
    if (!c) throw notFound('Customer');
    const [orders, entries, balances] = await Promise.all([
      this.prisma.customerOrder.findMany({
        where: { customerId: id },
        include: ORDER_INCLUDE,
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.prepaidEntry.findMany({
        where: { customerId: id },
        orderBy: [{ occurredAt: 'desc' }, { id: 'desc' }],
        take: 100,
      }),
      this.balances([id]),
    ]);
    return {
      ...this.formatCustomer(c, balances.get(id) ?? 0),
      orders: orders.map(formatOrder),
      entries: entries.map((e) => ({
        id: e.id,
        kind: e.kind,
        amountCents: e.amountCents,
        ticketId: e.ticketId,
        method: e.method,
        note: e.note,
        occurredAt: e.occurredAt.toISOString(),
      })),
    };
  }

  // ── Orders ────────────────────────────────────────────────────────────

  private async checkFields(
    tx: Tx,
    kind: 'STANDING' | 'ONE_OFF',
    dto: OrderUpdateDto,
  ) {
    if (kind === 'STANDING' && dto.weekdays === 0) {
      throw invalid('A standing order needs at least one weekday');
    }
    if (kind === 'ONE_OFF') {
      if (dto.weekdays !== 0) throw invalid('A pre-order has no weekdays');
      if (dto.endDate != null && dto.endDate !== dto.startDate) {
        throw invalid('A pre-order is for one date');
      }
    }
    if (dto.endDate && dto.endDate < dto.startDate) {
      throw invalid('The end date is before the start date');
    }
    const ids = dto.lines.map((l) => l.variantId);
    if (new Set(ids).size !== ids.length) throw invalid('A product repeats');
    const known = await tx.productVariant.count({
      where: { id: { in: ids }, isActive: true },
    });
    if (known !== ids.length) throw notFound('Variant');
  }

  private fields(kind: 'STANDING' | 'ONE_OFF', dto: OrderUpdateDto) {
    return {
      weekdays: dto.weekdays,
      startDate: asDate(dto.startDate),
      endDate:
        kind === 'ONE_OFF'
          ? asDate(dto.startDate)
          : dto.endDate
            ? asDate(dto.endDate)
            : null,
      pickupTime: dto.pickupTime,
      missedRule: dto.missedRule,
      note: dto.note ?? null,
    };
  }

  private async load(id: string) {
    const o = await this.prisma.customerOrder.findUnique({
      where: { id },
      include: ORDER_INCLUDE,
    });
    if (!o) throw notFound('Order');
    return formatOrder(o);
  }

  async listOrders(
    user: AuthenticatedUser,
    q: { customerId?: string; branchId?: string },
  ) {
    if (q.branchId) this.assertBranch(user, q.branchId);
    const scope = this.scope(user);
    const rows = await this.prisma.customerOrder.findMany({
      where: {
        ...(q.customerId ? { customerId: q.customerId } : {}),
        ...(q.branchId
          ? { branchId: q.branchId }
          : scope
            ? { branchId: { in: scope } }
            : {}),
      },
      include: ORDER_INCLUDE,
      orderBy: [{ status: 'asc' }, { pickupTime: 'asc' }, { id: 'asc' }],
      take: 500,
    });
    return { items: rows.map(formatOrder) };
  }

  async getOrder(user: AuthenticatedUser, id: string) {
    const o = await this.load(id);
    this.assertBranch(user, o.branchId);
    return o;
  }

  async createOrder(user: AuthenticatedUser, dto: OrderCreateDto) {
    const id = uuidv7();
    await this.prisma.$transaction((tx) =>
      this.createOrderIn(tx, user, id, dto),
    );
    return this.load(id);
  }

  /**
   * Writes a new order and its tickets in [tx]. A till that took it offline
   * passes its own order id and the ticket ids it made, by day (M33).
   * Every check comes before the first write.
   */
  async createOrderIn(
    tx: Tx,
    user: AuthenticatedUser,
    id: string,
    dto: OrderCreateDto,
    tillTickets: Readonly<Record<string, string>> = {},
  ) {
    this.assertBranch(user, dto.branchId);
    {
      const customer = await tx.customer.findUnique({
        where: { id: dto.customerId },
      });
      if (!customer?.isActive) throw notFound('Customer');
      const branch = await tx.branch.findUnique({
        where: { id: dto.branchId },
      });
      if (!branch) throw notFound('Branch');
      await this.checkFields(tx, dto.kind, dto);
      await tx.customerOrder.create({
        data: {
          id,
          customerId: dto.customerId,
          branchId: dto.branchId,
          kind: dto.kind,
          createdByStaffId: user.staffId,
          ...this.fields(dto.kind, dto),
          lines: {
            createMany: {
              data: dto.lines.map((l) => ({
                variantId: l.variantId,
                quantity: l.quantity,
              })),
            },
          },
        },
      });
      await this.tickets.rebuild(
        tx,
        id,
        this.clock.now(),
        undefined,
        tillTickets,
      );
      await this.audit(
        tx,
        user,
        'order.created',
        'customer_order',
        id,
        { kind: dto.kind, customerId: dto.customerId },
        dto.branchId,
      );
    }
  }

  private async mutate(
    user: AuthenticatedUser,
    id: string,
    action: string,
    data: Prisma.InputJsonValue,
    change: (
      tx: Tx,
      order: Prisma.CustomerOrderGetPayload<object>,
    ) => Promise<void>,
    from?: string,
    within?: Within,
  ) {
    const run = async (tx: Tx) => {
      const order = await tx.customerOrder.findUnique({ where: { id } });
      if (!order) throw notFound('Order');
      this.assertBranch(user, order.branchId);
      if (order.status === OrderStatus.ENDED) {
        throw new ConflictException({
          code: 'CONFLICT',
          message: 'This order has ended',
        });
      }
      await change(tx, order);
      await this.tickets.rebuild(
        tx,
        id,
        this.clock.now(),
        from,
        within?.tillTickets,
      );
      await this.audit(
        tx,
        user,
        action,
        'customer_order',
        id,
        data,
        order.branchId,
      );
    };
    // A till's record runs in the sync transaction and needs no answer.
    if (within) {
      await run(within.tx);
      return null;
    }
    await this.prisma.$transaction(run);
    return this.load(id);
  }

  updateOrder(
    user: AuthenticatedUser,
    id: string,
    dto: OrderUpdateDto,
    within?: Within,
  ) {
    return this.mutate(
      user,
      id,
      'order.updated',
      {
        lines: dto.lines.length,
        ...(dto.effectiveFrom ? { effectiveFrom: dto.effectiveFrom } : {}),
      },
      async (tx, order) => {
        await this.checkFields(tx, order.kind, dto);
        await tx.customerOrder.update({
          where: { id },
          data: this.fields(order.kind, dto),
        });
        await tx.customerOrderLine.deleteMany({ where: { orderId: id } });
        await tx.customerOrderLine.createMany({
          data: dto.lines.map((l) => ({
            orderId: id,
            variantId: l.variantId,
            quantity: l.quantity,
          })),
        });
      },
      dto.effectiveFrom,
      within,
    );
  }

  skip(user: AuthenticatedUser, id: string, date: string, within?: Within) {
    return this.mutate(
      user,
      id,
      'order.skipped',
      { date },
      async (tx) => {
        await tx.orderSkip.upsert({
          where: { orderId_date: { orderId: id, date: asDate(date) } },
          create: { orderId: id, date: asDate(date) },
          update: {},
        });
      },
      undefined,
      within,
    );
  }

  unskip(user: AuthenticatedUser, id: string, date: string, within?: Within) {
    return this.mutate(
      user,
      id,
      'order.updated',
      { unskip: date },
      (tx) =>
        tx.orderSkip
          .deleteMany({ where: { orderId: id, date: asDate(date) } })
          .then(() => undefined),
      undefined,
      within,
    );
  }

  pause(
    user: AuthenticatedUser,
    id: string,
    dto: OrderPauseDto,
    within?: Within,
  ) {
    if (dto.until && dto.until < dto.from) {
      throw invalid('The pause ends before it starts');
    }
    return this.mutate(
      user,
      id,
      'order.paused',
      { from: dto.from, until: dto.until ?? null },
      async (tx) => {
        await tx.customerOrder.update({
          where: { id },
          data: {
            status: OrderStatus.PAUSED,
            pausedFrom: asDate(dto.from),
            pausedUntil: dto.until ? asDate(dto.until) : null,
          },
        });
      },
      undefined,
      within,
    );
  }

  resume(user: AuthenticatedUser, id: string, within?: Within) {
    return this.mutate(
      user,
      id,
      'order.updated',
      { resumed: true },
      (tx) =>
        tx.customerOrder
          .update({
            where: { id },
            data: {
              status: OrderStatus.ACTIVE,
              pausedFrom: null,
              pausedUntil: null,
            },
          })
          .then(() => undefined),
      undefined,
      within,
    );
  }

  end(
    user: AuthenticatedUser,
    id: string,
    dto: OrderEndDto = {},
    within?: Within,
  ) {
    const data = dto.reason
      ? { ended: true, reason: dto.reason }
      : { ended: true };
    return this.mutate(
      user,
      id,
      'order.updated',
      data,
      (tx) =>
        tx.customerOrder
          .update({ where: { id }, data: { status: OrderStatus.ENDED } })
          .then(() => undefined),
      undefined,
      within,
    );
  }

  // ── Tickets ───────────────────────────────────────────────────────────

  private async ticketsWhere(where: Prisma.OrderTicketWhereInput) {
    const rows = await this.prisma.orderTicket.findMany({
      where,
      include: TICKET_INCLUDE,
      orderBy: [{ dueDate: 'asc' }, { pickupTime: 'asc' }, { id: 'asc' }],
    });
    const balances = await this.balances([
      ...new Set(rows.map((t) => t.customerId)),
    ]);
    return rows.map((t) => formatTicket(t, balances.get(t.customerId) ?? 0));
  }

  /** The device's branch: yesterday to the last day kept, for offline pickup. */
  async branchTickets(device: Device) {
    const branch = await this.prisma.branch.findUniqueOrThrow({
      where: { id: device.branchId },
    });
    const now = this.clock.now();
    const today = localDay(now, branch.timezone);
    return {
      generatedAt: now.toISOString(),
      today,
      items: await this.ticketsWhere({
        branchId: device.branchId,
        dueDate: {
          gte: asDate(daysBefore(today, 1)),
          lte: asDate(daysBefore(today, -TICKET_DAYS_AHEAD)),
        },
        status: { not: TicketStatus.SKIPPED },
      }),
    };
  }

  /**
   * What a till keeps so Pedidos works offline (M33): every customer with
   * their balance, and the branch's orders that haven't ended.
   */
  async tillData(device: Device) {
    const [customers, orders] = await Promise.all([
      this.prisma.customer.findMany({ orderBy: { name: 'asc' } }),
      this.prisma.customerOrder.findMany({
        where: {
          branchId: device.branchId,
          status: { not: OrderStatus.ENDED },
        },
        include: ORDER_INCLUDE,
        orderBy: { id: 'asc' },
      }),
    ]);
    const balances = await this.balances(customers.map((c) => c.id));
    // Skipped days keep their ticket on the server; a till that brings one
    // back offline reuses its id, as the server will.
    const branch = await this.prisma.branch.findUniqueOrThrow({
      where: { id: device.branchId },
    });
    const today = localDay(this.clock.now(), branch.timezone);
    const skipped = await this.prisma.orderTicket.findMany({
      where: {
        branchId: device.branchId,
        status: TicketStatus.SKIPPED,
        dueDate: {
          gte: asDate(daysBefore(today, 1)),
          lte: asDate(daysBefore(today, -TICKET_DAYS_AHEAD)),
        },
      },
      select: { id: true, orderId: true, dueDate: true },
      orderBy: { dueDate: 'asc' },
    });
    return {
      generatedAt: this.clock.now().toISOString(),
      customers: customers.map((c) =>
        this.formatCustomer(c, balances.get(c.id) ?? 0),
      ),
      orders: orders.map(formatOrder),
      skippedTickets: skipped.map((t) => ({
        id: t.id,
        orderId: t.orderId,
        dueDate: dayOf(t.dueDate),
      })),
    };
  }

  /** Baker's totals and the counter's list for one day (M7.4). */
  async pickList(user: AuthenticatedUser, branchId: string, date: string) {
    this.assertBranch(user, branchId);
    const tickets = await this.ticketsWhere({
      branchId,
      dueDate: asDate(date),
      status: { not: TicketStatus.SKIPPED },
    });
    const totals = new Map<
      string,
      {
        variantId: string;
        productName: string;
        variantName: string;
        quantity: number;
      }
    >();
    for (const t of tickets) {
      for (const l of t.lines) {
        const e = totals.get(l.variantId) ?? {
          variantId: l.variantId,
          productName: l.productName,
          variantName: l.variantName,
          quantity: 0,
        };
        e.quantity += l.quantity;
        totals.set(l.variantId, e);
      }
    }
    return {
      date,
      totals: [...totals.values()].sort((a, b) =>
        a.productName.localeCompare(b.productName),
      ),
      tickets,
    };
  }

  /**
   * Nightly (M6 brief 2): yesterday's pending tickets are missed, and charged
   * unless the order says not to; then every order gets its tickets ahead.
   */
  async runNightly() {
    const now = this.clock.now();
    const branches = await this.prisma.branch.findMany();
    let missed = 0;
    for (const b of branches) {
      const today = localDay(now, b.timezone);
      const due = await this.prisma.orderTicket.findMany({
        where: {
          branchId: b.id,
          status: TicketStatus.PENDING,
          dueDate: { lt: asDate(today) },
        },
        include: { order: { select: { missedRule: true } } },
      });
      for (const t of due) {
        await this.prisma.$transaction(async (tx) => {
          const { count } = await tx.orderTicket.updateMany({
            where: { id: t.id, status: TicketStatus.PENDING },
            data: { status: TicketStatus.MISSED },
          });
          if (count === 0) return;
          missed++;
          if (t.order.missedRule === MissedRule.CHARGE) {
            await tx.prepaidEntry.create({
              data: {
                id: uuidv7(),
                customerId: t.customerId,
                kind: PrepaidKind.MISSED,
                amountCents: -t.totalCents,
                ticketId: t.id,
                occurredAt: now,
              },
            });
          }
          await tx.auditLog.create({
            data: {
              id: uuidv7(),
              occurredAt: now,
              action: 'order.missed',
              branchId: t.branchId,
              entityType: 'order_ticket',
              entityId: t.id,
              data: {
                charged: t.order.missedRule === MissedRule.CHARGE,
                totalCents: t.totalCents,
              },
            },
          });
        });
      }
    }
    const orders = await this.prisma.customerOrder.findMany({
      where: { status: { not: OrderStatus.ENDED } },
      select: { id: true },
    });
    for (const o of orders) {
      await this.prisma.$transaction((tx) =>
        this.tickets.rebuild(tx, o.id, now),
      );
    }
    return { missed, orders: orders.length };
  }
}
