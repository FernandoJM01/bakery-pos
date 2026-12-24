#!/bin/sh
# Starts the bakery's data from zero (after a demo, before going live) and
# keeps its setup: the catalog (products, photos, prices, categories, taxes),
# the ticket, the branches, the owners and the registered tablets.
#
# Erased: sales, payments, refunds, cash shifts and counts, stock (production,
# waste, counts, transfers), orders and oven tickets, the audit log, every
# session and every non-owner employee. A backup is written first, so the
# erase can be undone by restoring it.
#
#   ssh -t panad@pos-laptop "wsl -d Ubuntu -u pos -- sh /opt/bakery-pos/deploy/reiniciar-datos.sh"
set -eu
cd "$(dirname "$0")"

echo "Esto BORRA ventas, turnos, inventario, pedidos, bitacora y empleados"
echo "(menos los duenos). Se quedan catalogo, ticket, sucursales y tabletas."
printf 'Escribe BORRAR para continuar: '
read -r answer
if [ "$answer" != "BORRAR" ]; then
  echo "No borre nada."
  exit 1
fi

echo "Respaldando..."
docker exec bakery-pos-backup-1 sh /backup.sh now

docker exec -i bakery-pos-db-1 psql -U pos -d pos -At -v ON_ERROR_STOP=1 <<'SQL'
BEGIN;
TRUNCATE approval, audit_log, auth_session, cash_count, cash_movement,
  cash_shift, cash_shift_note, customer, customer_order, customer_order_line,
  order_skip, order_ticket, order_ticket_line, oven_ticket, payment,
  prepaid_entry, production_entry, refund, refund_line, sale, sale_discount,
  sale_line, sale_voided_line, stock_check, stock_count, stock_count_line,
  stock_event, stock_lot, stock_transfer, stock_transfer_line, stock_waste,
  sync_inbox, sync_quarantine;
DELETE FROM device WHERE status = 'REVOKED';
UPDATE device SET pending_records = NULL, pending_reported_at = NULL;
DELETE FROM staff_branch WHERE staff_id IN (SELECT id FROM staff WHERE role <> 'OWNER');
DELETE FROM staff WHERE role <> 'OWNER';
COMMIT;
SELECT 'Quedan: ' || (SELECT count(*) FROM staff) || ' dueno(s), '
  || (SELECT count(*) FROM product WHERE is_active) || ' productos, '
  || (SELECT count(*) FROM device) || ' tableta(s), '
  || (SELECT count(*) FROM sale) || ' ventas.';
SQL
echo "Listo. Las tabletas toman el cambio en su proxima sincronizacion."
