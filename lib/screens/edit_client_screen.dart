import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../db/database_helper.dart';

class EditClientScreen extends StatefulWidget {
  final Map<String, dynamic> client;
  const EditClientScreen({super.key, required this.client});
  @override
  State<EditClientScreen> createState() => _EditClientScreenState();
}

class _EditClientScreenState extends State<EditClientScreen> {
  final nameCtrl = TextEditingController();
  final pickupCtrl = TextEditingController();
  final amountCtrl = TextEditingController(); 
  String tourTotal = "0.00"; 
  List<Map<String, dynamic>> paymentHistory = [];
  Map<String, dynamic>? tourInfo;
  
  final String terminosLegales = """
1. RESERVAS: El abono inicial garantiza el cupo y no es reembolsable.
2. CANCELACIONES: No hay devolución.
3. ITINERARIO: Sujeto a cambios por fuerza mayor.
4. EQUIPAJE: No nos hacemos responsables por objetos olvidados.
5. PUNTUALIDAD: Tiempo máximo de espera: 10 minutos.
""";

  @override
  void initState() { super.initState(); _loadData(); }

  void _loadData() async {
    nameCtrl.text = widget.client['name'] ?? '';
    pickupCtrl.text = widget.client['pickup_location'] ?? '';
    tourTotal = (widget.client['total_price'] ?? 0.0).toString();
    final db = await DatabaseHelper.instance.database;
    final history = await db.query('client_payments', where: 'client_id = ?', whereArgs: [widget.client['id']], orderBy: 'id DESC');
    final tourData = await db.query('tours', where: 'id = ?', whereArgs: [widget.client['tour_id']]);
    setState(() { paymentHistory = history; if (tourData.isNotEmpty) tourInfo = tourData.first; });
  }

  double get totalPagado => paymentHistory.fold(0.0, (sum, item) => sum + (item['amount'] as num));
  double get deuda => (double.tryParse(tourTotal) ?? 0.0) - totalPagado;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF2F4F8);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? const Color(0xFFBDBDBD) : Colors.grey; 
    final inputFill = isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF8FAFC);
    
    double deudaSegura = double.parse(deuda.toStringAsFixed(2));
    double totalSeguro = double.tryParse(tourTotal) ?? 0.0;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: Text("Gestión de Cliente", style: TextStyle(color: textColor, fontWeight: FontWeight.w900)), centerTitle: true, backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: textColor)),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20), boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]), child: Column(children: [
            _compactInput(Icons.person, nameCtrl, "Nombre", textColor, inputFill, subTextColor), const SizedBox(height: 15),
            _compactInput(Icons.location_on, pickupCtrl, "Recogida", textColor, inputFill, subTextColor),
          ])),
          const SizedBox(height: 20),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20), boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]), child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_miniFin("Total", "\$${totalSeguro.toStringAsFixed(2)}", textColor, subTextColor), _miniFin("Abonado", "\$${totalPagado.toStringAsFixed(2)}", Colors.blue, subTextColor)]),
            Padding(padding: const EdgeInsets.symmetric(vertical: 15), child: Divider(color: isDark ? Colors.white24 : Colors.grey[300])),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(deudaSegura <= 0.01 ? "ESTADO" : "PENDIENTE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: subTextColor)), Text(deudaSegura <= 0.01 ? "PAGADO ✅" : "\$${deudaSegura.toStringAsFixed(2)}", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: deudaSegura <= 0.01 ? Colors.green : Colors.redAccent))])
          ])),
          const SizedBox(height: 20),
          if (deudaSegura > 0.01) SizedBox(width: double.infinity, height: 55, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), onPressed: _showPaymentOptions, icon: const Icon(Icons.attach_money, color: Colors.white), label: const Text("REGISTRAR PAGO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))),
          const SizedBox(height: 25),
          Align(alignment: Alignment.centerLeft, child: Text("  Historial", style: TextStyle(fontWeight: FontWeight.bold, color: subTextColor))),
          const SizedBox(height: 10),
          Container(constraints: const BoxConstraints(minHeight: 100, maxHeight: 300), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(15)), child: paymentHistory.isEmpty ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text("Sin pagos", style: TextStyle(color: subTextColor)))) : ListView.separated(shrinkWrap: true, padding: const EdgeInsets.all(5), itemCount: paymentHistory.length, separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? Colors.white10 : Colors.grey[200]), itemBuilder: (ctx, i) { final p = paymentHistory[i]; return ListTile(dense: true, leading: CircleAvatar(backgroundColor: Colors.green.withOpacity(0.1), radius: 15, child: const Icon(Icons.check, color: Colors.green, size: 16)), title: Text(p['payment_method'], style: TextStyle(fontWeight: FontWeight.bold, color: textColor)), subtitle: Text(DateFormat('dd/MM HH:mm').format(DateTime.parse(p['date'])), style: TextStyle(color: subTextColor)), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text("\$${(p['amount'] as num).toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)), IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _deletePayment(p['id']))])); }))
        ]))),
        Container(padding: const EdgeInsets.all(20), color: cardColor, child: Column(children: [
          SizedBox(width: double.infinity, height: 50, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF3F51B5) : const Color(0xFF1E293B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: _saveChanges, child: const Text("GUARDAR CAMBIOS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton.icon(icon: Icon(Icons.visibility, color: textColor), style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), side: BorderSide(color: isDark ? Colors.white24 : Colors.grey)), onPressed: () => _genPdf(false), label: Text("Ver Recibo", style: TextStyle(color: textColor)))),
            const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(icon: const Icon(Icons.share, color: Colors.white), style: ElevatedButton.styleFrom(backgroundColor: isDark ? Colors.grey[800] : const Color(0xFF3F51B5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: () => _genPdf(true), label: const Text("Enviar PDF", style: TextStyle(color: Colors.white))))
          ])
        ]))
      ]),
    );
  }

  // WIDGETS
  Widget _compactInput(IconData icon, TextEditingController ctrl, String hint, Color textColor, Color fillColor, Color hintColor) => TextField(controller: ctrl, style: TextStyle(color: textColor), decoration: InputDecoration(prefixIcon: Icon(icon, color: hintColor), labelText: hint, labelStyle: TextStyle(color: hintColor), filled: true, fillColor: fillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)));
  Widget _miniFin(String label, String value, Color color, Color subColor) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(fontSize: 11, color: subColor, fontWeight: FontWeight.bold)), Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color))]);
  
  // FUNCIONES DE PAGO Y GUARDADO
  void _showPaymentOptions() { HapticFeedback.selectionClick(); showDialog(context: context, builder: (ctx) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: const Text("Registrar Pago"), content: Column(mainAxisSize: MainAxisSize.min, children: [ListTile(title: const Text("Liquidar Total"), leading: const Icon(Icons.check_circle, color: Colors.green), onTap: () { Navigator.pop(ctx); _askMethod(deuda); }), ListTile(title: const Text("Otro monto"), leading: const Icon(Icons.edit, color: Colors.blue), onTap: () { Navigator.pop(ctx); _showManualAmountDialog(); })]))); }
  void _showManualAmountDialog() { amountCtrl.clear(); showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text("Monto"), content: TextField(controller: amountCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), autofocus: true, decoration: const InputDecoration(prefixText: "\$ ", border: OutlineInputBorder())), actions: [ElevatedButton(onPressed: () { double val = double.tryParse(amountCtrl.text.replaceAll(',', '.')) ?? 0; if (val > 0) { Navigator.pop(ctx); _askMethod(val); } }, child: const Text("Continuar"))])); }
  void _askMethod(double amount) { showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text("Método"), content: Row(children: [Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.green), onPressed: () { Navigator.pop(ctx); _insertPayment(amount, "Efectivo"); }, child: const Text("Efectivo", style: TextStyle(color: Colors.white)))), const SizedBox(width: 10), Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.blue), onPressed: () { Navigator.pop(ctx); _insertPayment(amount, "Transferencia"); }, child: const Text("Transf.", style: TextStyle(color: Colors.white))))]))); }
  Future<void> _insertPayment(double amount, String method) async { HapticFeedback.mediumImpact(); final db = await DatabaseHelper.instance.database; await db.insert('client_payments', {'client_id': widget.client['id'], 'amount': amount, 'payment_method': method, 'date': DateTime.now().toString()}); await _recalculateAndUpdate(); }
  Future<void> _deletePayment(int id) async { HapticFeedback.vibrate(); final db = await DatabaseHelper.instance.database; await db.delete('client_payments', where: 'id = ?', whereArgs: [id]); await _recalculateAndUpdate(); }
  Future<void> _recalculateAndUpdate() async { final db = await DatabaseHelper.instance.database; final history = await db.query('client_payments', where: 'client_id = ?', whereArgs: [widget.client['id']]); double nuevoTotalPagado = history.fold(0.0, (sum, item) => sum + (item['amount'] as num)); double totalPrecio = double.tryParse(tourTotal) ?? 0.0; int status = (totalPrecio - nuevoTotalPagado) <= 0.1 ? 1 : 0; await db.update('clients', {'paid': nuevoTotalPagado, 'paid_status': status}, where: 'id = ?', whereArgs: [widget.client['id']]); _loadData(); }
  void _saveChanges() async { HapticFeedback.lightImpact(); final db = await DatabaseHelper.instance.database; await db.update('clients', {'name': nameCtrl.text, 'pickup_location': pickupCtrl.text}, where: 'id = ?', whereArgs: [widget.client['id']]); if (mounted) Navigator.pop(context); }

  // PDF
  Future<void> _genPdf(bool share) async {
    final pdf = pw.Document();
    pw.MemoryImage? logo;
    pw.MemoryImage? codigoImg;
    try { logo = pw.MemoryImage((await rootBundle.load('assets/logo.png')).buffer.asUint8List()); } catch (_) {}
    try { codigoImg = pw.MemoryImage((await rootBundle.load('assets/codigo.png')).buffer.asUint8List()); } catch (_) {}
    final totalVal = double.tryParse(tourTotal) ?? 0;

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(35),
      build: (ctx) {
        return pw.Column(children: [
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              if (logo != null) pw.Container(height: 65, width: 65, decoration: const pw.BoxDecoration(color: PdfColors.green50, shape: pw.BoxShape.circle), child: pw.ClipOval(child: pw.Image(logo))),
              pw.SizedBox(height: 5),
              pw.Text("WONDERFUL TOURS", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.green900)),
            ]),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [pw.Text("RECIBO", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)), pw.Text("Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}"), pw.Text("Ref: #${widget.client['id']}")])
          ]),
          pw.Divider(thickness: 2, color: PdfColors.green900),
          pw.SizedBox(height: 10),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text("CLIENTE:", style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)), pw.Text(nameCtrl.text.toUpperCase(), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))]),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [pw.Text("TOUR:", style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)), pw.Text((tourInfo?['name'] ?? 'Tour').toUpperCase(), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))]),
          ]),
          pw.SizedBox(height: 20),
          pw.Table(border: pw.TableBorder.all(color: PdfColors.grey300), children: [
            pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColors.grey100), children: [pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text("FECHA", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))), pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text("MÉTODO", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))), pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text("MONTO", textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)))]),
            ...paymentHistory.map((p) => pw.TableRow(children: [pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat('dd/MM/yyyy').format(DateTime.parse(p['date'])))), pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(p['payment_method'])), pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text("\$${(p['amount'] as num).toStringAsFixed(2)}", textAlign: pw.TextAlign.right))]))
          ]),
          pw.SizedBox(height: 15),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.end, children: [pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [pw.Text("Total: \$${totalVal.toStringAsFixed(2)}"), pw.Text("Abonado: -\$${totalPagado.toStringAsFixed(2)}"), pw.SizedBox(height: 5), pw.Text("SALDO: \$${deuda.toStringAsFixed(2)}", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: deuda > 0.1 ? PdfColors.red : PdfColors.green))])]),
          pw.Spacer(),
          pw.Row(children: [
            if (codigoImg != null) pw.Container(height: 80, width: 80, child: pw.Image(codigoImg)),
            pw.SizedBox(width: 20),
            // --- AQUÍ EL CAMBIO: TÉRMINOS A 12 PT ---
            pw.Expanded(child: pw.Text(terminosLegales, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey800), textAlign: pw.TextAlign.justify))
          ])
        ]);
      }
    ));
    if (share) await Printing.sharePdf(bytes: await pdf.save(), filename: 'Recibo.pdf'); else await Printing.layoutPdf(onLayout: (_) => pdf.save());
  }
}