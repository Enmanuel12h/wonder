import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';

class AddClientScreen extends StatefulWidget {
  final int tourId;
  final String tourPrice;
  const AddClientScreen({super.key, required this.tourId, required this.tourPrice});
  @override
  State<AddClientScreen> createState() => _AddClientScreenState();
}

class _AddClientScreenState extends State<AddClientScreen> {
  final nameCtrl = TextEditingController();
  final paidCtrl = TextEditingController();
  final pickupCtrl = TextEditingController();
  final manualPriceCtrl = TextEditingController();
  int quantity = 1;
  int discountOption = 0;
  double basePrice = 0.0;
  String paymentMethod = "Efectivo";
  bool showLocations = false;
  final Color kPrimaryColor = const Color(0xFF3F51B5);

  @override
  void initState() {
    super.initState();
    basePrice = double.tryParse(widget.tourPrice.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    manualPriceCtrl.text = basePrice.toStringAsFixed(2);
    paidCtrl.addListener(() => setState(() {}));
    manualPriceCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() { nameCtrl.dispose(); paidCtrl.dispose(); pickupCtrl.dispose(); manualPriceCtrl.dispose(); super.dispose(); }

  double get precioUnitario => double.tryParse(manualPriceCtrl.text.replaceAll(',', '.')) ?? basePrice;
  double get totalCobro => (precioUnitario * quantity) * (discountOption == 1 ? 0.95 : (discountOption == 2 ? 0.90 : (discountOption == 3 ? 0.85 : 1.0)));
  double get totalAbonado => double.tryParse(paidCtrl.text.replaceAll(',', '.')) ?? 0.0;
  double get saldoPendiente => totalCobro - totalAbonado;

  Future<void> _saveClient() async {
    if (nameCtrl.text.trim().isEmpty) { HapticFeedback.vibrate(); return; }
    try {
      HapticFeedback.mediumImpact();
      final db = await DatabaseHelper.instance.database;
      int clientId = await db.insert('clients', {'tour_id': widget.tourId, 'name': nameCtrl.text.trim(), 'seats': quantity, 'pickup_location': pickupCtrl.text.trim(), 'pickup_time': 'Pendiente', 'is_picked_up': 0, 'position': 0, 'total_price': totalCobro, 'paid': totalAbonado, 'paid_status': saldoPendiente <= 0.1 ? 1 : 0});
      if (totalAbonado > 0) await db.insert('client_payments', {'client_id': clientId, 'amount': totalAbonado, 'payment_method': paymentMethod, 'date': DateTime.now().toIso8601String()});
      if (mounted) Navigator.pop(context, true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // COLORES SEGUROS
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF6F8FA);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? const Color(0xFFBDBDBD) : const Color(0xFF616161);
    final inputFill = isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFFAFAFA);
    final iconColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: Text("Nuevo Pasajero", style: TextStyle(color: textColor, fontWeight: FontWeight.w800)), centerTitle: true, backgroundColor: bgColor, elevation: 0, leading: IconButton(icon: Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(10)), child: Icon(Icons.arrow_back_ios_new, size: 18, color: textColor)), onPressed: () => Navigator.pop(context))),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _sectionTitle("Información", Icons.person_outline, subtitleColor),
          _buildCard(color: cardColor, isDark: isDark, child: Column(children: [
            _customTextField(controller: nameCtrl, label: "Nombre Completo", icon: Icons.account_circle, fillColor: inputFill, textColor: textColor),
            const SizedBox(height: 20),
            
            // SELECTOR HÍBRIDO (Diseño Clásico + Dropdown)
            Row(children: [
              Icon(Icons.groups, color: subtitleColor), const SizedBox(width: 10), Text("Asientos", style: TextStyle(fontWeight: FontWeight.bold, color: subtitleColor)), const Spacer(),
              _circleBtn(Icons.remove, () { HapticFeedback.selectionClick(); if (quantity > 1) setState(() => quantity--); }, cardColor, iconColor, isDark),
              
              PopupMenuButton<int>(offset: const Offset(0, 40), color: cardColor, initialValue: quantity, onSelected: (v) { HapticFeedback.lightImpact(); setState(() => quantity = v); }, itemBuilder: (c) => List.generate(12, (i) => PopupMenuItem(value: i + 1, child: Center(child: Text("${i + 1}", style: TextStyle(fontWeight: FontWeight.bold, color: textColor))))), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text("$quantity", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kPrimaryColor)))),
              
              _circleBtn(Icons.add, () { HapticFeedback.selectionClick(); setState(() => quantity++); }, cardColor, iconColor, isDark),
            ]),
          ])),
          const SizedBox(height: 25),
          _sectionTitle("Pago", Icons.monetization_on_outlined, subtitleColor),
          _buildCard(color: cardColor, isDark: isDark, child: Column(children: [
            _customTextField(controller: paidCtrl, label: "Abono", icon: Icons.attach_money, isNumber: true, fillColor: inputFill, textColor: textColor),
            const SizedBox(height: 15),
            Row(children: [Expanded(child: _paymentOption("Efectivo", Icons.money, cardColor, textColor)), Expanded(child: _paymentOption("Depósito", Icons.account_balance, cardColor, textColor))])
          ])),
          const SizedBox(height: 25),
          _sectionTitle("Logística", Icons.map_outlined, subtitleColor),
          _pickupField(cardColor, textColor, inputType: inputFill),
          const SizedBox(height: 25),
          _priceExpansion(cardColor, textColor, inputFill),
        ]))),
        _footerContainer(cardColor, textColor, subtitleColor),
      ]),
    );
  }

  // WIDGETS
  Widget _sectionTitle(String t, IconData i, Color c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [Icon(i, size: 18, color: c), const SizedBox(width: 8), Text(t.toUpperCase(), style: TextStyle(color: c, fontWeight: FontWeight.w600))]));
  Widget _buildCard({required Widget child, required Color color, required bool isDark}) => Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20), boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)], border: isDark ? Border.all(color: Colors.white10) : null), child: child);
  Widget _customTextField({required TextEditingController controller, required String label, required IconData icon, bool isNumber = false, required Color fillColor, required Color textColor}) => TextField(controller: controller, keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text, style: TextStyle(color: textColor, fontWeight: FontWeight.bold), decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, color: kPrimaryColor.withOpacity(0.7)), filled: true, fillColor: fillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none), labelStyle: const TextStyle(color: Colors.grey), hintStyle: const TextStyle(color: Colors.grey)));
  Widget _circleBtn(IconData icon, VoidCallback onTap, Color bg, Color iconCol, bool isDark) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(50), child: Container(width: 40, height: 40, decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: isDark ? Colors.white24 : Colors.grey)), child: Icon(icon, color: iconCol, size: 20)));
  Widget _paymentOption(String label, IconData icon, Color cardColor, Color textColor) { bool sel = paymentMethod == label; return GestureDetector(onTap: () => setState(() => paymentMethod = label), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: sel ? cardColor : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: sel ? [const BoxShadow(color: Colors.black12, blurRadius: 5)] : []), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 18, color: sel ? kPrimaryColor : Colors.grey), const SizedBox(width: 8), Text(label, style: TextStyle(color: sel ? kPrimaryColor : Colors.grey, fontWeight: FontWeight.bold))]))); }
  Widget _pickupField(Color cardColor, Color textColor, {Color? inputType}) => Container(decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)), child: Column(children: [TextField(controller: pickupCtrl, style: TextStyle(color: textColor), decoration: InputDecoration(labelText: "Punto de Encuentro", prefixIcon: const Icon(Icons.location_on_outlined, color: Colors.redAccent), border: InputBorder.none, contentPadding: const EdgeInsets.all(20), labelStyle: const TextStyle(color: Colors.grey), suffixIcon: IconButton(icon: Icon(showLocations ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: kPrimaryColor), onPressed: () => setState(() => showLocations = !showLocations)))), if (showLocations) Column(children: ["San Miguel", "Usulután", "San Salvador"].map((place) => ListTile(title: Text(place, style: TextStyle(color: textColor)), onTap: () => setState(() { pickupCtrl.text = place; showLocations = false; }))).toList())]));
  Widget _priceExpansion(Color cardColor, Color textColor, Color inputFill) => Container(decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)), child: Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(leading: const Icon(Icons.local_offer, color: Colors.orange), title: Text("Configurar Precio", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)), children: [Padding(padding: const EdgeInsets.all(15.0), child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [0, 5, 10, 15].map((d) => ChoiceChip(label: Text(d == 0 ? "Normal" : "-$d%"), selected: discountOption == d ~/ 5, onSelected: (_)=>setState(()=>discountOption=d ~/ 5))).toList()), const SizedBox(height: 15), _customTextField(controller: manualPriceCtrl, label: "Precio Unitario", icon: Icons.edit_note, isNumber: true, fillColor: inputFill, textColor: textColor)]))])));
  Widget _footerContainer(Color cardColor, Color textColor, Color subTitleColor) => Container(padding: const EdgeInsets.fromLTRB(25, 20, 25, 30), decoration: BoxDecoration(color: cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(30)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]), child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Total", style: TextStyle(color: subTitleColor, fontSize: 12)), Text("\$${totalCobro.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: textColor))]), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text("Pendiente", style: TextStyle(color: Colors.red[300], fontSize: 12, fontWeight: FontWeight.bold)), Text("\$${saldoPendiente.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: Colors.redAccent))])]), const SizedBox(height: 20), SizedBox(width: double.infinity, height: 55, child: ElevatedButton(onPressed: _saveClient, style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))), child: const Text("GUARDAR CLIENTE", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white))))]));
}