import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart'; // Importante para themeNotifier
import '../db/database_helper.dart';
import 'add_tour_screen.dart';
import 'tour_detail_screen.dart';

class TourListScreen extends StatefulWidget {
  const TourListScreen({super.key});
  @override
  State<TourListScreen> createState() => _TourListScreenState();
}

class _TourListScreenState extends State<TourListScreen> {
  List<Map<String, dynamic>> activeTours = [];
  List<Map<String, dynamic>> pastTours = [];
  bool isLoading = true;
  bool showSummary = false;
  Map<String, double> totals = {'rec': 0.0, 'pend': 0.0, 'gas': 0.0};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() async {
    // Simulación de carga para efecto Skeleton
    if (isLoading) await Future.delayed(const Duration(milliseconds: 600));

    try {
      final db = await DatabaseHelper.instance.database;
      final tData = await db.query('tours');
      final clients = await db.query('clients');
      List<Map<String, dynamic>> expenses = [];
      try { expenses = await db.query('expenses'); } catch (_) {}

      DateTime now = DateTime.now();
      DateTime today = DateTime(now.year, now.month, now.day);
      List<Map<String, dynamic>> active = [];
      List<Map<String, dynamic>> past = [];

      for (var t in tData) {
        try {
          String dateRaw = t['date'].toString().split(' al ').first;
          final parts = dateRaw.split('/');
          if (parts.length == 3) {
            final tourDate = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
            tourDate.isBefore(today) ? past.add(t) : active.add(t);
          } else { active.add(t); }
        } catch (_) { active.add(t); }
      }

      // Ordenar
      active.sort((a, b) => (a['date'] ?? '').toString().split('/').reversed.join().compareTo((b['date'] ?? '').toString().split('/').reversed.join()));
      past.sort((a, b) => (b['date'] ?? '').toString().split('/').reversed.join().compareTo((a['date'] ?? '').toString().split('/').reversed.join()));

      // Calcular totales
      double rec = clients.fold(0.0, (sum, c) => sum + ((c['paid'] ?? 0) as num).toDouble());
      double pend = clients.fold(0.0, (sum, c) => sum + (((c['total_price'] ?? 0) as num) - ((c['paid'] ?? 0) as num)).toDouble());
      double gas = expenses.fold(0.0, (sum, e) => sum + ((e['amount'] ?? 0) as num).toDouble());

      if (mounted) {
        setState(() {
          activeTours = active;
          pastTours = past;
          totals = {'rec': rec, 'pend': pend, 'gas': gas};
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Detectamos el tema
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text("WONDERFUL", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        actions: [
          // --- BOTÓN DE CAMBIO DE TEMA ---
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
            },
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => showSummary = !showSummary);
            },
            icon: Icon(showSummary ? Icons.close_rounded : Icons.bar_chart_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                height: showSummary ? 150 : 0,
                margin: EdgeInsets.only(bottom: showSummary ? 20 : 0),
                child: SingleChildScrollView(child: _buildSummaryCard(isDark)),
              ),

              if (activeTours.isNotEmpty) _header("PRÓXIMOS", isDark),
              ...activeTours.map((t) => _tourCard(t, true, isDark)).toList(),

              if (pastTours.isNotEmpty) _header("HISTORIAL", isDark),
              ...pastTours.map((t) => _tourCard(t, false, isDark)).toList(),
            ],
          ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: isDark ? const Color(0xFF3F51B5) : const Color(0xFF0F172A),
        onPressed: () async {
          HapticFeedback.mediumImpact();
          final refresh = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTourScreen()));
          if (refresh == true) {
            setState(() => isLoading = true);
            _refresh();
          }
        },
        child: const Icon(Icons.add_rounded, size: 32, color: Colors.white),
      ),
    );
  }

  Widget _header(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.grey, letterSpacing: 1.5)),
    );
  }

  Widget _tourCard(Map<String, dynamic> tour, bool isActive, bool isDark) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
        border: isDark ? Border.all(color: Colors.white10) : null
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () async {
            HapticFeedback.selectionClick();
            await Navigator.push(context, MaterialPageRoute(builder: (_) => TourDetailScreen(tour: tour)));
            _refresh();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green.withOpacity(0.1) : (isDark ? Colors.white10 : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isActive ? Icons.map_rounded : Icons.history_rounded,
                    color: isActive ? Colors.green : (isDark ? Colors.white54 : Colors.grey),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tour['name'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                      const SizedBox(height: 4),
                      Text(tour['date'], style: TextStyle(color: isDark ? Colors.white38 : Colors.grey[500], fontSize: 13)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: isDark ? Colors.white24 : Colors.grey[300]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(bool isDark) {
    // El resumen siempre se ve bien oscuro, incluso en modo claro
    const bg = Color(0xFF0F172A); 
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _stat("Ingresos", totals['rec']!, Colors.green),
          _stat("Pendiente", totals['pend']!, Colors.orangeAccent),
          _stat("Gastos", totals['gas']!, Colors.redAccent),
        ],
      ),
    );
  }

  Widget _stat(String label, double val, Color col) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 4),
        Text("\$${val.toStringAsFixed(0)}", style: TextStyle(color: col, fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }
}