import 'package:flutter/material.dart';
import '../db/database_helper.dart';

class TourExpensesScreen extends StatefulWidget {
  final int tourId;
  const TourExpensesScreen({super.key, required this.tourId});

  @override
  State<TourExpensesScreen> createState() => _TourExpensesScreenState();
}

class _TourExpensesScreenState extends State<TourExpensesScreen> {
  final descCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  List<Map<String, dynamic>> expenses = [];
  String newPaymentMethod = "Efectivo";
  String newExpenseType = "Tour"; 
  String listFilter = "Todos"; 

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() async {
    final db = await DatabaseHelper.instance.database;
    final data = await db.query('expenses', where: 'tour_id = ?', whereArgs: [widget.tourId], orderBy: 'id DESC');
    setState(() => expenses = data);
  }

  void _addExpense() async {
    if (descCtrl.text.isEmpty || amountCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Faltan datos"), backgroundColor: Colors.orange)
      );
      return;
    }
    try {
      final db = await DatabaseHelper.instance.database;
      String cleanAmount = amountCtrl.text.replaceAll(',', '.');
      await db.insert('expenses', {
        'tour_id': widget.tourId,
        'description': descCtrl.text,
        'amount': double.tryParse(cleanAmount) ?? 0.0,
        'payment_method': newPaymentMethod,
        'expense_type': newExpenseType
      });
      descCtrl.clear();
      amountCtrl.clear();
      FocusScope.of(context).unfocus(); 
      _refresh();
    } catch (e) {
      print("ERROR DB: $e");
    }
  }

  void _delete(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    // --- MODO OSCURO ---
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF2F4F8);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    // Color fijo
    final inputBg = isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF5F5F5);

    double totalTour = expenses.where((e) => e['expense_type'] == 'Tour').fold(0.0, (sum, e) => sum + (e['amount'] as num));
    double totalMio = expenses.where((e) => e['expense_type'] == 'Mio').fold(0.0, (sum, e) => sum + (e['amount'] as num));
    double totalTercero = expenses.where((e) => e['expense_type'] == 'Tercero').fold(0.0, (sum, e) => sum + (e['amount'] as num));
    double totalGeneral = totalTour + totalMio + totalTercero;

    List<Map<String, dynamic>> filteredList = expenses;
    if (listFilter != "Todos") {
      filteredList = expenses.where((e) => e['expense_type'] == listFilter).toList();
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text("Finanzas", style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 24)),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 20, offset: const Offset(0, 5))],
              border: isDark ? Border.all(color: Colors.white10) : null
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _input(descCtrl, "Concepto", Icons.edit, inputBg, textColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: _input(amountCtrl, "\$0", Icons.attach_money, inputBg, textColor, isNum: true),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _modernChip("Tour", Colors.blue, Icons.business_center, cardColor, textColor, isDark),
                      const SizedBox(width: 8),
                      _modernChip("Mio", Colors.green, Icons.person, cardColor, textColor, isDark),
                      const SizedBox(width: 8),
                      _modernChip("Tercero", Colors.orange, Icons.groups, cardColor, textColor, isDark),
                      Container(height: 25, width: 1, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 12)),
                      _methodIcon("Efectivo", Icons.attach_money, isDark), 
                      const SizedBox(width: 5),
                      _methodIcon("Transferencia", Icons.account_balance, isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _addExpense,
                    style: ElevatedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF3F51B5) : const Color(0xFF1E293B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: const Text("REGISTRAR GASTO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _summaryCard("OPERATIVO", totalTour, Colors.blue, cardColor),
                const SizedBox(width: 8),
                _summaryCard("PERSONAL", totalMio, Colors.green, cardColor),
                const SizedBox(width: 8),
                _summaryCard("TERCEROS", totalTercero, Colors.orange, cardColor),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Container(
            height: 35,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _tabFilter("Todos", isDark),
                const SizedBox(width: 10),
                _tabFilter("Tour", isDark),
                const SizedBox(width: 10),
                _tabFilter("Mio", isDark),
                const SizedBox(width: 10),
                _tabFilter("Tercero", isDark),
              ],
            ),
          ),
          
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredList.length,
              itemBuilder: (ctx, i) {
                final e = filteredList[i];
                Color col = e['expense_type'] == 'Mio' ? Colors.green : (e['expense_type'] == 'Tercero' ? Colors.orange : Colors.blue);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: cardColor, 
                    borderRadius: BorderRadius.circular(16),
                    border: isDark ? Border.all(color: Colors.white10) : null
                  ),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: col.withOpacity(0.1), child: Icon(Icons.receipt_long, color: col, size: 20)),
                    title: Text(e['description'], style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                    subtitle: Text("${e['payment_method']} • ${e['expense_type']}", style: const TextStyle(color: Colors.grey)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text("-\$${(e['amount'] as num).toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold, color: col, fontSize: 16)),
                        IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.grey, size: 18), onPressed: () => _delete(e['id'])),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: SafeArea(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("TOTAL ACUMULADO", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
                      Text("Gastos del tour", style: TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                  Text(
                    "\$${totalGeneral.toStringAsFixed(2)}",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: textColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _input(TextEditingController c, String hint, IconData icon, Color bg, Color text, {bool isNum = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: c,
        keyboardType: isNum ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        style: TextStyle(color: text),
        decoration: InputDecoration(
          border: InputBorder.none, 
          hintText: hint, 
          hintStyle: const TextStyle(color: Colors.grey),
          icon: Icon(icon, size: 18, color: Colors.grey)
        ),
      ),
    );
  }

  Widget _modernChip(String label, Color color, IconData icon, Color cardColor, Color textColor, bool isDark) {
    bool isSelected = newExpenseType == label;
    return GestureDetector(
      onTap: () => setState(() => newExpenseType = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? color : (isDark ? Colors.white24 : Colors.grey)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: isSelected ? Colors.white : Colors.grey),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _methodIcon(String label, IconData icon, bool isDark) {
    bool isSelected = newPaymentMethod == label;
    return GestureDetector(
      onTap: () => setState(() => newPaymentMethod = label),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? (isDark ? Colors.white : Colors.black87) : (isDark ? Colors.white10 : const Color(0xFFF5F5F5)), 
          shape: BoxShape.circle
        ),
        child: Icon(icon, size: 18, color: isSelected ? (isDark ? Colors.black : Colors.white) : Colors.grey),
      ),
    );
  }

  Widget _summaryCard(String title, double amount, Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.2))),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 8, fontWeight: FontWeight.bold)),
            Text("\$${amount.toStringAsFixed(0)}", style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Widget _tabFilter(String label, bool isDark) {
    bool active = listFilter == label;
    Color activeBg = isDark ? Colors.white : Colors.black87;
    return GestureDetector(
      onTap: () => setState(() => listFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(color: active ? activeBg : Colors.transparent, borderRadius: BorderRadius.circular(20)),
        child: Center(
          child: Text(label, style: TextStyle(color: active ? (isDark ? Colors.black : Colors.white) : Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ),
    );
  }
}