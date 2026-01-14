import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:intl/intl.dart';
import '../db/database_helper.dart';

class AddTourScreen extends StatefulWidget {
  const AddTourScreen({super.key});
  @override
  State<AddTourScreen> createState() => _AddTourScreenState();
}

class _AddTourScreenState extends State<AddTourScreen> with SingleTickerProviderStateMixin {
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();
  bool isMultiDay = false;

  final Color kPrimary = const Color(0xFF3F51B5);

  @override
  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // VARIABLES SEGURAS (Sin colores nulos)
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.white38 : const Color(0xFFBDBDBD); 
    final btnColor = isDark ? const Color(0xFF3F51B5) : const Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text("Planificar Viaje", style: TextStyle(fontWeight: FontWeight.w900, color: textColor)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (ctx, val, child) => Transform.scale(scale: val, child: child),
              child: Icon(Icons.directions_bus_filled_rounded, size: 60, color: kPrimary),
            ),
            const SizedBox(height: 30),

            _buildField(nameCtrl, "Destino", Icons.map_rounded, cardColor, textColor, hintColor),
            const SizedBox(height: 15),
            _buildField(priceCtrl, "Precio p/p \$", Icons.monetization_on_rounded, cardColor, textColor, hintColor, isNum: true),

            const SizedBox(height: 30),
            _buildAnimatedToggle(cardColor, isDark),
            const SizedBox(height: 20),
            _buildAnimatedDateSelector(cardColor, textColor, hintColor),
            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity, height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: btnColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 5,
                  shadowColor: Colors.black.withOpacity(0.3),
                ),
                onPressed: _saveTour,
                child: const Text("GUARDAR RUTA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedToggle(Color cardColor, bool isDark) {
    final textInactive = isDark ? Colors.white38 : const Color(0xFFBDBDBD);
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() { isMultiDay = !isMultiDay; if (!isMultiDay) endDate = startDate; else endDate = startDate.add(const Duration(days: 1)); });
      },
      child: Container(
        width: double.infinity, height: 55,
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
        child: Stack(children: [
          AnimatedAlign(duration: const Duration(milliseconds: 300), curve: Curves.easeInOutBack, alignment: isMultiDay ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: MediaQuery.of(context).size.width * 0.43, margin: const EdgeInsets.symmetric(horizontal: 5), height: 45, decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(25)))),
          Row(children: [
            Expanded(child: Center(child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: !isMultiDay ? Colors.white : textInactive), child: const Text("1 DÍA")))),
            Expanded(child: Center(child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isMultiDay ? Colors.white : textInactive), child: const Text("VARIOS DÍAS")))),
          ])
        ]),
      ),
    );
  }

  Widget _buildAnimatedDateSelector(Color cardColor, Color textColor, Color hintColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
      child: Column(children: [
        _dateTile("SALIDA", startDate, textColor, hintColor, (d) => setState(() { startDate = d; if(isMultiDay && startDate.isAfter(endDate)) endDate = startDate.add(const Duration(days: 1)); if(!isMultiDay) endDate = d; })),
        AnimatedCrossFade(
          firstChild: Container(height: 0),
          secondChild: Column(children: [Divider(indent: 20, endIndent: 20, height: 1, color: hintColor.withOpacity(0.1)), _dateTile("REGRESO", endDate, textColor, hintColor, (d) => setState(() => endDate = d))]),
          crossFadeState: isMultiDay ? CrossFadeState.showSecond : CrossFadeState.showFirst, duration: const Duration(milliseconds: 400),
        )
      ]),
    );
  }

  Widget _buildField(TextEditingController c, String hint, IconData icon, Color cardColor, Color textColor, Color hintColor, {bool isNum = false}) {
    return Container(
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]),
      child: TextField(controller: c, keyboardType: isNum ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text, style: TextStyle(fontWeight: FontWeight.bold, color: textColor), decoration: InputDecoration(prefixIcon: Icon(icon, color: kPrimary.withOpacity(0.7)), hintText: hint, hintStyle: TextStyle(color: hintColor), border: InputBorder.none, contentPadding: const EdgeInsets.all(20))),
    );
  }

  Widget _dateTile(String label, DateTime date, Color textColor, Color hintColor, Function(DateTime) onSelect) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () async {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime(2030), builder: (ctx, child) => Theme(data: isDark ? ThemeData.dark() : Theme.of(context).copyWith(colorScheme: ColorScheme.light(primary: kPrimary)), child: child!));
        if (d != null) onSelect(d);
      },
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: hintColor, letterSpacing: 1)), const SizedBox(height: 5), Text(DateFormat('dd / MM / yyyy').format(date), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor))]), Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kPrimary.withOpacity(0.1), shape: BoxShape.circle), child: Icon(Icons.calendar_today_rounded, color: kPrimary, size: 20))])),
    );
  }

  Future<void> _saveTour() async {
    if (nameCtrl.text.isEmpty || priceCtrl.text.isEmpty) { HapticFeedback.vibrate(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Completa todos los campos"))); return; }
    try {
      HapticFeedback.mediumImpact();
      final db = await DatabaseHelper.instance.database;
      await db.insert('tours', {'name': nameCtrl.text.trim(), 'price': double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0, 'date': isMultiDay ? "${DateFormat('dd/MM').format(startDate)} al ${DateFormat('dd/MM/yyyy').format(endDate)}" : DateFormat('dd/MM/yyyy').format(startDate), 'status': 0});
      if (mounted) Navigator.pop(context, true);
    } catch (_) {}
  }
}