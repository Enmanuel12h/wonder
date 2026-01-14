import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import 'add_client_screen.dart';
import 'edit_client_screen.dart';
import 'tour_expenses_screen.dart';
import 'tour_summary_screen.dart';
import 'tour_recommendations_screen.dart';

class TourDetailScreen extends StatefulWidget {
  final Map<String, dynamic> tour;
  const TourDetailScreen({super.key, required this.tour});

  @override
  State<TourDetailScreen> createState() => _TourDetailScreenState();
}

class _TourDetailScreenState extends State<TourDetailScreen> {
  List<Map<String, dynamic>> clients = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshClients();
  }

  void _refreshClients() async {
    setState(() => isLoading = true);
    // Pequeña espera para suavizar la transición
    await Future.delayed(const Duration(milliseconds: 200));
    final db = await DatabaseHelper.instance.database;
    final data = await db.query('clients', where: 'tour_id = ?', whereArgs: [widget.tour['id']]);

    List<Map<String, dynamic>> sorted = List.from(data);
    sorted.sort((a, b) {
      int sA = a['paid_status'] ?? 0;
      int sB = b['paid_status'] ?? 0;
      if (sA != sB) return sA.compareTo(sB);
      return (a['name'] ?? '').compareTo(b['name'] ?? '');
    });

    if (mounted) setState(() { clients = sorted; isLoading = false; });
  }

  void _deleteClient(int id, String name) {
    HapticFeedback.vibrate();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Eliminar Pasajero"),
        content: Text("¿Borrar a $name?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("CANCELAR")),
          TextButton(
            onPressed: () async {
              final db = await DatabaseHelper.instance.database;
              await db.delete('clients', where: 'id = ?', whereArgs: [id]);
              await db.delete('client_payments', where: 'client_id = ?', whereArgs: [id]);
              Navigator.pop(ctx);
              _refreshClients();
            },
            child: const Text("ELIMINAR", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // --- MODO OSCURO ---
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF2F4F8);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final iconColor = isDark ? Colors.white70 : Colors.grey;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("GESTIONAR VIAJE", style: TextStyle(color: iconColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            Text(widget.tour['name'].toString().toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 16)),
          ],
        ),
        actions: [
          _iconAction(Icons.receipt_long_rounded, iconColor, () => Navigator.push(context, MaterialPageRoute(builder: (_) => TourExpensesScreen(tourId: widget.tour['id'])))),
          _iconAction(Icons.pie_chart_rounded, iconColor, () => Navigator.push(context, MaterialPageRoute(builder: (_) => TourSummaryScreen(tour: widget.tour)))),
          _iconAction(Icons.map_rounded, iconColor, () => Navigator.push(context, MaterialPageRoute(builder: (_) => TourRecommendationsScreen(tourId: widget.tour['id'], tourDestination: widget.tour['name'])))),
          const SizedBox(width: 10),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : clients.isEmpty
              ? Center(child: Text("Sin pasajeros", style: TextStyle(color: iconColor.withOpacity(0.5))))
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                  itemCount: clients.length,
                  itemBuilder: (ctx, i) => _buildPassengerCard(clients[i], isDark, textColor),
                ),
      floatingActionButton: FloatingActionButton.extended(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
        label: const Text("NUEVO PASAJERO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: isDark ? const Color(0xFF3F51B5) : const Color(0xFF0F172A),
        onPressed: () async {
          HapticFeedback.selectionClick();
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AddClientScreen(tourId: widget.tour['id'], tourPrice: widget.tour['price'].toString())));
          if (result == true) _refreshClients();
        },
      ),
    );
  }

  Widget _iconAction(IconData icon, Color color, VoidCallback onTap) => IconButton(icon: Icon(icon, color: color, size: 26), onPressed: onTap);

  Widget _buildPassengerCard(Map<String, dynamic> client, bool isDark, Color textColor) {
    bool isPaid = (client['paid_status'] == 1);
    double debt = ((client['total_price'] ?? 0) - (client['paid'] ?? 0)).toDouble();
    if (debt < 0.1) debt = 0;
    String name = client['name'] ?? "?";
    String initials = name.isNotEmpty ? name[0].toUpperCase() : "?";
    
    // Colores de tarjeta
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final subText = isDark ? Colors.grey[400]! : Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: cardBg, 
        borderRadius: BorderRadius.circular(24), 
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))], 
        border: isDark ? Border.all(color: Colors.white10) : null
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () async {
            HapticFeedback.selectionClick();
            await Navigator.push(context, MaterialPageRoute(builder: (_) => EditClientScreen(client: client)));
            _refreshClients();
          },
          onLongPress: () => _deleteClient(client['id'], client['name']),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Row(
              children: [
                Stack(children: [
                  Container(width: 55, height: 55, decoration: BoxDecoration(color: isPaid ? (isDark ? Colors.white10 : const Color(0xFFF8FAFC)) : const Color(0xFFFEF2F2).withOpacity(isDark ? 0.1 : 1), shape: BoxShape.circle, border: Border.all(color: isPaid ? Colors.transparent : Colors.red.withOpacity(0.3))), child: Center(child: Text(initials, style: TextStyle(fontWeight: FontWeight.w900, color: isPaid ? Colors.grey : Colors.red, fontSize: 18)))),
                  Positioned(bottom: -2, right: -2, child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: textColor, shape: BoxShape.circle, border: Border.all(color: cardBg, width: 2)), child: Text("${client['seats'] ?? 1}", style: TextStyle(color: cardBg, fontSize: 11, fontWeight: FontWeight.bold))))
                ]),
                const SizedBox(width: 20),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: textColor)), const SizedBox(height: 6), Row(children: [Icon(Icons.location_on_rounded, size: 14, color: subText), const SizedBox(width: 4), Expanded(child: Text(client['pickup_location'] ?? "Sin ubicación", style: TextStyle(color: subText, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis))])])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [if (!isPaid) ...[Text("PENDIENTE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: subText)), Text("\$${debt.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFFEF4444)))] else ...[Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF10B981)), const SizedBox(width: 5), const Text("PAGADO", style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 11))]))]])
              ],
            ),
          ),
        ),
      ),
    );
  }
}