// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/format.dart';
import '../models/sale.dart';
import '../models/sale_page.dart';
import '../models/sale_status_group.dart';

part 'sales_api_client.g.dart';

@RestApi()
abstract class SalesApiClient {
  factory SalesApiClient(Dio dio, {String? baseUrl}) = _SalesApiClient;

  /// Sales for the back office, newest first.
  ///
  /// Owners (`reports.all`) see every branch. Staff with only `reports.branch` see their own branches;.
  /// asking for another branch returns 403.
  ///
  /// [from] - Sales that occurred at or after this time.
  ///
  /// [to] - Sales that occurred before this time.
  ///
  /// [folio] - Exact folio, for example `SUC1-02-000153`.
  ///
  /// [q] - Part of a folio or of a product name sold, ignoring case.
  ///
  /// [statusGroup] - Only completed sales, those with a refund (partial or whole), or cancelled ones.
  @GET('/v1/sales')
  Future<SalePage> listSales({
    @Query('limit') int? limit = 50,
    @Query('from') DateTime? from,
    @Query('to') DateTime? to,
    @Query('branchId') String? branchId,
    @Query('deviceId') String? deviceId,
    @Query('folio') String? folio,
    @Query('q') String? q,
    @Query('statusGroup') SaleStatusGroup? statusGroup,
    @Query('cursor') String? cursor,
  });

  /// The sales the list's filters match, as CSV or Excel.
  ///
  /// One row per sale, newest first, with the date on the branch's clock and pesos with two.
  /// decimals; at most 20,000 rows. Same branch rules as `listSales`.
  ///
  /// [from] - Sales that occurred at or after this time.
  ///
  /// [to] - Sales that occurred before this time.
  ///
  /// [folio] - Exact folio, for example `SUC1-02-000153`.
  ///
  /// [q] - Part of a folio or of a product name sold, ignoring case.
  ///
  /// [statusGroup] - Only completed sales, those with a refund (partial or whole), or cancelled ones.
  @GET('/v1/sales/export')
  @DioResponseType(ResponseType.stream)
  Stream<String> exportSales({
    @Query('format') required Format format,
    @Query('from') DateTime? from,
    @Query('to') DateTime? to,
    @Query('branchId') String? branchId,
    @Query('deviceId') String? deviceId,
    @Query('folio') String? folio,
    @Query('q') String? q,
    @Query('statusGroup') SaleStatusGroup? statusGroup,
  });

  /// Find a sale of this till's branch by folio, to refund or void it
  @GET('/v1/sales/lookup')
  Future<Sale> lookupSale({@Query('folio') required String folio});

  /// One sale with its lines, discounts, payments and refunds
  @GET('/v1/sales/{saleId}')
  Future<Sale> getSale({@Path('saleId') required String saleId});
}
