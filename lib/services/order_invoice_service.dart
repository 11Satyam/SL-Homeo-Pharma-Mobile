import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/dashboard_data.dart';
import '../models/login_response.dart';
import '../models/order_record.dart';

class OrderInvoiceService {
  OrderInvoiceService._();

  static Future<File> generatePdf({
    required OrderRecord order,
    LoginUser? staff,
    LoginDistributor? distributor,
  }) async {
    final pdf = pw.Document();
    final logo = await _loadLogo();
    final number = order.number.isEmpty ? 'ORD-${order.id}' : order.number;
    final created = order.createdAt;
    final dateLabel = created == null
        ? '—'
        : '${created.day.toString().padLeft(2, '0')}/'
              '${created.month.toString().padLeft(2, '0')}/'
              '${created.year}';
    final timeLabel = created == null
        ? ''
        : '${created.hour.toString().padLeft(2, '0')}:'
              '${created.minute.toString().padLeft(2, '0')}';
    final invoiceNo = order.invoice?.trim().isNotEmpty == true
        ? order.invoice!.trim()
        : number;
    final sellerName = (distributor?.name.trim().isNotEmpty == true)
        ? distributor!.name.trim()
        : 'SL HOMOEO PHARMA';
    final sellerArea = distributor?.area.trim() ?? '';
    final sellerPhone = distributor?.phone.trim() ?? '';
    final staffName = order.staff.name.isNotEmpty
        ? order.staff.name
        : (staff?.name.trim() ?? '');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null) ...[
                pw.Container(
                  width: 54,
                  height: 54,
                  decoration: pw.BoxDecoration(
                    borderRadius: pw.BorderRadius.circular(10),
                    image: pw.DecorationImage(
                      image: logo,
                      fit: pw.BoxFit.contain,
                    ),
                  ),
                ),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SL HOMOEO PHARMA',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#1B5E20'),
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      sellerName,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (sellerArea.isNotEmpty)
                      pw.Text(
                        sellerArea,
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                    if (sellerPhone.isNotEmpty)
                      pw.Text(
                        'Phone: $sellerPhone',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#E8F5E9'),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Text(
                      'INVOICE',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        color: PdfColor.fromHex('#1B5E20'),
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    invoiceNo,
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  pw.Text(
                    timeLabel.isEmpty ? dateLabel : '$dateLabel  $timeLabel',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F5F8F5'),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColor.fromHex('#DCE8DD')),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Bill To',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        order.shop.name.isEmpty
                            ? 'Unknown Shop'
                            : order.shop.name,
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _meta('Order No', number),
                      _meta(
                        'Status',
                        order.status == OrderStatus.unknown &&
                                order.rawStatus.isNotEmpty
                            ? order.rawStatus
                            : order.status.label,
                      ),
                      if (staffName.isNotEmpty) _meta('Sales Staff', staffName),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const [
              '#',
              'Product',
              'SKU',
              'Qty',
              'Rate',
              'Disc',
              'Tax',
              'Amount',
            ],
            data: [
              for (var i = 0; i < order.items.length; i++)
                [
                  '${i + 1}',
                  order.items[i].name,
                  order.items[i].sku.isEmpty ? '—' : order.items[i].sku,
                  '${order.items[i].qty}${order.items[i].unit.isEmpty ? '' : ' ${order.items[i].unit}'}',
                  _money(order.items[i].price),
                  _money(order.items[i].discount),
                  _money(order.items[i].tax),
                  _money(order.items[i].total),
                ],
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#2E7D32'),
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellAlignments: {
              0: pw.Alignment.center,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
              6: pw.Alignment.centerRight,
              7: pw.Alignment.centerRight,
            },
            columnWidths: {
              0: const pw.FixedColumnWidth(22),
              1: const pw.FlexColumnWidth(3.2),
              2: const pw.FlexColumnWidth(1.4),
              3: const pw.FlexColumnWidth(1.1),
              4: const pw.FlexColumnWidth(1.3),
              5: const pw.FlexColumnWidth(1.1),
              6: const pw.FlexColumnWidth(1.1),
              7: const pw.FlexColumnWidth(1.4),
            },
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#DCE8DD'),
              width: 0.6,
            ),
            headerAlignments: {
              0: pw.Alignment.center,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
              6: pw.Alignment.centerRight,
              7: pw.Alignment.centerRight,
            },
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 5,
              vertical: 6,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 220,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F5F8F5'),
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColor.fromHex('#DCE8DD')),
              ),
              child: pw.Column(
                children: [
                  _totalRow('Subtotal', _money(order.subtotal)),
                  _totalRow('Discount', _money(order.discountTotal)),
                  _totalRow('Tax', _money(order.taxTotal)),
                  pw.Divider(color: PdfColor.fromHex('#C8E6C9'), height: 14),
                  _totalRow('Grand Total', _money(order.total), bold: true),
                ],
              ),
            ),
          ),
          if (order.remarks != null && order.remarks!.trim().isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'Remarks',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              order.remarks!.trim(),
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
            ),
          ],
          pw.SizedBox(height: 24),
          pw.Divider(color: PdfColor.fromHex('#DCE8DD')),
          pw.SizedBox(height: 8),
          pw.Text(
            'Thank you for your business.',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#1B5E20'),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'This is a computer-generated invoice from SL Homoeo Pharma field app.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final safeName = number.replaceAll(RegExp(r'[^\w\-]+'), '_');
    final file = File('${dir.path}/Invoice_$safeName.pdf');
    await file.writeAsBytes(await pdf.save(), flush: true);
    return file;
  }

  static Future<void> shareInvoice({
    required OrderRecord order,
    LoginUser? staff,
    LoginDistributor? distributor,
  }) async {
    final file = await generatePdf(
      order: order,
      staff: staff,
      distributor: distributor,
    );
    final number = order.number.isEmpty ? 'ORD-${order.id}' : order.number;
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: 'application/pdf',
            name: 'Invoice_$number.pdf',
          ),
        ],
        subject: 'Invoice $number',
        title: 'Share Invoice',
      ),
    );
  }

  static pw.Widget _meta(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.TextSpan(
              text: value,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _totalRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: bold ? 11 : 9,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: bold ? 12 : 9,
              fontWeight: pw.FontWeight.bold,
              color: bold ? PdfColor.fromHex('#1B5E20') : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  static String _money(double value) {
    return formatInr(value).replaceAll('₹ ', 'Rs ');
  }

  static Future<pw.ImageProvider?> _loadLogo() async {
    try {
      final data = await rootBundle.load('asset/images/slpharma-logo.png');
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (error) {
      debugPrint('Invoice logo skipped: $error');
      return null;
    }
  }
}
