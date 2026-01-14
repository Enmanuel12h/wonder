import 'package:flutter/material.dart';
import '../db/database_helper.dart';

class TourSummaryScreen extends StatefulWidget {
  final Map<String, dynamic> tour; 
  const TourSummaryScreen({super.key, required this.tour});

  @override
  State<TourSummaryScreen> createState() => _TourSummaryScreenState();
}

class _TourSummaryScreenState extends State<TourSummaryScreen> {
  double totalRecaudado = 0;
  double totalEfectivo = 0;
  double totalTransferencia = 0;
  double totalGastos = 0;
  int totalPasajeros = 0;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  void _loadSummary() async {
    final db = await DatabaseHelper.instance.database;
    final int tourId = widget.tour['id'];

    final payments = await db.rawQuery('''
      SELECT p.amount, p.payment_method 
      FROM client_payments p
      JOIN clients c ON p.client_id = c.id
      WHERE c.tour_id = ?
    ''', [tourId]);

    final expenses = await db.query('expenses', where: 'tour_id = ?', whereArgs: [tourId]);
    final clients = await db.query('clients', where: 'tour_id = ?', whereArgs: [tourId]);

    double cash = 0;
    double transf = 0;
    for (var p in payments) {
      double amt = (p['amount'] as num).toDouble();
      if (p['payment_method'] == 'Efectivo') {
        cash += amt;
      } else {
        transf += amt;
      }
    }

    double expensesSum = expenses.fold(0.0, (sum, e) => sum + (e['amount'] as num).toDouble());

    setState(() {
      totalEfectivo = cash;
      totalTransferencia = transf;
      totalRecaudado = cash + transf;
      totalGastos = expensesSum;
      totalPasajeros = clients.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    // --- MODO OSCURO ---
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF2F4F8);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.white54 : Colors.grey;

    double gananciaNeta = totalRecaudado - totalGastos;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text("Resumen: ${widget.tour['name']}", style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: bgColor, // El AppBar se funde con el fondo
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // TARJETA DE INGRESOS
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(25),
                boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15)],
                border: isDark ? Border.all(color: Colors.white10) : null
              ),
              child: Column(
                children: [
                  Text("RECAUDACIÓN TOTAL", style: TextStyle(color: subTextColor, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 5),
                  Text("\$${totalRecaudado.toStringAsFixed(2)}", 
                    style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Colors.green)),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 15), child: Divider(color: isDark ? Colors.white12 : Colors.grey[200])),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _methodDetail("EFECTIVO", totalEfectivo, Icons.attach_money, Colors.green, textColor, subTextColor),
                      Container(width: 1, height: 40, color: isDark ? Colors.white12 : Colors.grey[200]),
                      _methodDetail("TRANSFERENCIA", totalTransferencia, Icons.account_balance, Colors.blue, textColor, subTextColor),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                _smallCard("GASTOS", "\$${totalGastos.toStringAsFixed(2)}", Colors.redAccent, Icons.trending_down, cardColor, subTextColor, textColor, isDark),
                const SizedBox(width: 12),
                _smallCard("PASAJEROS", "$totalPasajeros", Colors.orange, Icons.people, cardColor, subTextColor, textColor, isDark),
              ],
            ),

            const SizedBox(height: 15),

            // GANANCIA NETA
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A), // Siempre oscuro para destacar
                borderRadius: BorderRadius.circular(25),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
                border: Border.all(color: Colors.white10)
              ),
              child: Column(
                children: [
                  const Text("GANANCIA NETA", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                  Text("\$${gananciaNeta.toStringAsFixed(2)}", 
                    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: gananciaNeta >= 0 ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      gananciaNeta >= 0 ? "BALANCE POSITIVO" : "BALANCE NEGATIVO", 
                      style: TextStyle(color: gananciaNeta >= 0 ? Colors.greenAccent : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _methodDetail(String label, double amount, IconData icon, Color color, Color textColor, Color subColor) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 9, color: subColor, fontWeight: FontWeight.bold)),
        Text("\$${amount.toStringAsFixed(2)}", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
      ],
    );
  }

  Widget _smallCard(String title, String value, Color color, IconData icon, Color bg, Color subColor, Color textCol, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: isDark ? Border.all(color: Colors.white10) : null
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: subColor, fontSize: 10, fontWeight: FontWeight.bold)),
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textCol)),
          ],
        ),
      ),
    );
  }
}