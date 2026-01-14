import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:share_plus/share_plus.dart';
import '../db/database_helper.dart';

class TourRecommendationsScreen extends StatefulWidget {
  final int tourId;
  final String tourDestination;

  const TourRecommendationsScreen({
    super.key,
    required this.tourId,
    required this.tourDestination,
  });

  @override
  State<TourRecommendationsScreen> createState() => _TourRecommendationsScreenState();
}

class _TourRecommendationsScreenState extends State<TourRecommendationsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> itinerary = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() { if (mounted) setState(() {}); });
    _loadData();
  }

  int _parseTimeToMinutes(String? timeStr) {
    if (timeStr == null || timeStr == "Pendiente" || timeStr.isEmpty) return 99999;
    try {
      final parts = timeStr.split(' ');
      final timeParts = parts[0].split(':');
      int hour = int.parse(timeParts[0]);
      int minutes = int.parse(timeParts[1]);
      String ampm = parts[1];
      if (ampm == "PM" && hour != 12) hour += 12;
      if (ampm == "AM" && hour == 12) hour = 0;
      return hour * 60 + minutes;
    } catch (e) { return 99999; }
  }

  Future<void> _loadData() async {
    final db = await DatabaseHelper.instance.database;
    var cData = await db.query('clients', where: 'tour_id = ?', whereArgs: [widget.tourId], orderBy: 'position ASC');
    var iData = await db.query('itinerary', where: 'tour_id = ?', whereArgs: [widget.tourId], orderBy: 'position ASC');

    List<Map<String, dynamic>> sortedClients = List.from(cData);
    List<Map<String, dynamic>> sortedItinerary = List.from(iData);

    sortedClients.sort((a, b) {
      int timeA = _parseTimeToMinutes(a['pickup_time']);
      int timeB = _parseTimeToMinutes(b['pickup_time']);
      if (timeA != timeB) return timeA.compareTo(timeB);
      return (a['position'] ?? 0).compareTo(b['position'] ?? 0);
    });

    sortedItinerary.sort((a, b) {
      int timeA = _parseTimeToMinutes(a['event_time']);
      int timeB = _parseTimeToMinutes(b['event_time']);
      if (timeA != timeB) return timeA.compareTo(timeB);
      return (a['position'] ?? 0).compareTo(b['position'] ?? 0);
    });

    if (mounted) {
      setState(() {
        clients = sortedClients;
        itinerary = sortedItinerary;
        isLoading = false;
      });
    }
  }

  Future<void> _updatePositions(bool isClient) async {
    final db = await DatabaseHelper.instance.database;
    final list = isClient ? clients : itinerary;
    final table = isClient ? 'clients' : 'itinerary';
    for (int i = 0; i < list.length; i++) {
      await db.update(table, {'position': i}, where: 'id = ?', whereArgs: [list[i]['id']]);
    }
  }

  void _shareData() {
    bool isRecogida = _tabController.index == 0;
    String text = isRecogida ? "🚐 RUTA DE RECOGIDA" : "🗺️ ITINERARIO DE VIAJE";
    text += "\n${widget.tourDestination.toUpperCase()}\n━━━━━━━━━━━━━━━━━━\n\n";
    final list = isRecogida ? clients : itinerary;
    if (list.isEmpty) text += "No hay datos registrados.\n";
    for (var item in list) {
      if (isRecogida) {
        String status = (item['is_picked_up'] ?? 0) == 1 ? "✅ SUBIÓ" : "⏳ ESPERA";
        text += "👤 ${item['name']} ${(item['manual_added']==1) ? '(Extra)' : ''}\n📍 ${item['pickup_location'] ?? 'Sin lugar'}\n🕒 ${item['pickup_time'] ?? 'Pendiente'}  [$status]\n──────────────────\n";
      } else {
        text += "🕒 ${item['event_time'] ?? 'Pendiente'}\n✨ ${item['event_name']}\n📍 ${item['event_location'] ?? ''}\n──────────────────\n";
      }
    }
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    // --- MODO OSCURO ---
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final primaryColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final accentColor = const Color(0xFF3F51B5);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(widget.tourDestination.toUpperCase(), style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontSize: 16)),
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        actions: [
          IconButton(
            onPressed: _shareData, 
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: primaryColor.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(Icons.share, size: 20, color: primaryColor),
            )
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark ? const Color(0xFF020617) : Colors.white,
          unselectedLabelColor: isDark ? Colors.white60 : Colors.grey,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            color: isDark ? Colors.white : primaryColor,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4))]
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          tabs: const [
            Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.directions_bus_filled, size: 18), SizedBox(width: 8), Text("RECOGIDA")])),
            Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.map, size: 18), SizedBox(width: 8), Text("ITINERARIO")])),
          ],
        ),
      ),
      body: isLoading 
        ? Center(child: CircularProgressIndicator(color: accentColor))
        : TabBarView(
            controller: _tabController,
            children: [
              _buildReorderableList(true, cardColor, textColor, isDark), 
              _buildReorderableList(false, cardColor, textColor, isDark)
            ],
          ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? Colors.white : primaryColor,
        icon: Icon(Icons.add, color: isDark ? Colors.black : Colors.white),
        label: Text(_tabController.index == 0 ? "PASAJERO EXTRA" : "ACTIVIDAD", style: TextStyle(color: isDark ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _tabController.index == 0 ? _addClientManualDialog(isDark) : _addPuntoDialog(isDark),
      ),
    );
  }

  Widget _buildReorderableList(bool isClientTab, Color cardColor, Color textColor, bool isDark) {
    final list = isClientTab ? clients : itinerary;
    if (list.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.dashboard_customize_outlined, size: 60, color: Colors.grey[400]),
        const SizedBox(height: 10),
        Text("Lista vacía", style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold))
      ]));
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
      itemCount: list.length,
      onReorder: (oldIdx, newIdx) {
        setState(() {
          if (newIdx > oldIdx) newIdx -= 1;
          final item = list.removeAt(oldIdx);
          list.insert(newIdx, item);
        });
        _updatePositions(isClientTab);
      },
      proxyDecorator: (child, index, animation) => Material(elevation: 10, color: Colors.transparent, child: child),
      itemBuilder: (ctx, i) {
        final item = list[i];
        return _buildCard(item, isClientTab, i, list.length, cardColor, textColor, isDark);
      },
    );
  }

  Widget _buildCard(Map<String, dynamic> item, bool isClient, int index, int total, Color cardColor, Color textColor, bool isDark) {
    final bool isPicked = isClient && (item['is_picked_up'] ?? 0) == 1;
    final bool isManual = isClient && (item['manual_added'] ?? 0) == 1;
    final String time = isClient ? (item['pickup_time'] ?? "Pendiente") : (item['event_time'] ?? "Pendiente");
    final bool canDelete = !isClient || isManual;
    
    // Color de línea seguro
    final Color lineColor = isDark ? Colors.white12 : const Color(0xFFE0E0E0); // Gris 300 fijo

    return Container(
      key: ValueKey("${isClient ? 'c' : 'i'}${item['id']}"),
      margin: const EdgeInsets.only(bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 40,
              child: Column(
                children: [
                  Expanded(child: Container(width: 2, color: index == 0 ? Colors.transparent : lineColor)),
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    width: 14, height: 14,
                    decoration: BoxDecoration(
                      color: isPicked ? Colors.green : (time == "Pendiente" ? Colors.grey[400] : const Color(0xFF3F51B5)),
                      shape: BoxShape.circle,
                      border: Border.all(color: isDark ? const Color(0xFF020617) : Colors.white, width: 2),
                    ),
                  ),
                  Expanded(child: Container(width: 2, color: index == total - 1 ? Colors.transparent : lineColor)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => _pickTime(item['id'], isClient, isDark),
                  onLongPress: canDelete 
                    ? () => _confirmDelete(item['id'], isClient, isClient ? item['name'] : item['event_name'])
                    : () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("🔒 Cliente de BD (No editable)"), duration: Duration(seconds: 1))),
                  
                  child: Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                      border: isManual ? Border.all(color: Colors.orange.withOpacity(0.5), width: 1.5) : (isDark ? Border.all(color: Colors.white10) : null)
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          if (isClient)
                            GestureDetector(
                              onTap: () async {
                                final db = await DatabaseHelper.instance.database;
                                await db.update('clients', {'is_picked_up': !isPicked ? 1 : 0}, where: 'id = ?', whereArgs: [item['id']]);
                                _loadData();
                              },
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: isPicked ? Colors.green : (isDark ? Colors.white38 : const Color(0xFFE0E0E0)), width: 2),
                                  color: isPicked ? Colors.green : Colors.transparent
                                ),
                                child: isPicked ? const Icon(Icons.check, size: 14, color: Colors.white) : const SizedBox(width: 14, height: 14),
                              ),
                            )
                          else
                            Icon(Icons.location_on_rounded, size: 20, color: isDark ? Colors.white38 : Colors.grey[400]),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        isClient ? item['name'] : item['event_name'],
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: isPicked ? Colors.grey : textColor,
                                          decoration: isPicked ? TextDecoration.lineThrough : null
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isManual)
                                      Container(
                                        margin: const EdgeInsets.only(left: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: Colors.orange.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                                        child: const Text("EXTRA", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.orange)),
                                      )
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (isClient ? item['pickup_location'] : item['event_location']) ?? "Sin ubicación",
                                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFEEEEEE))
                                ),
                                child: Text(time, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF3F51B5))),
                              ),
                              const SizedBox(height: 4),
                              Icon(Icons.drag_handle_rounded, size: 16, color: Colors.grey[500])
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addPuntoDialog(bool isDark) { _genericAddDialog(false, isDark); }
  void _addClientManualDialog(bool isDark) { _genericAddDialog(true, isDark); }

  void _genericAddDialog(bool isClient, bool isDark) {
    final t1 = TextEditingController();
    final t2 = TextEditingController();
    final bgDialog = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textCol = isDark ? Colors.white : Colors.black;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgDialog,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isClient ? "Agregar Pasajero Extra" : "Agregar Actividad", style: TextStyle(color: textCol)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogInput(t1, isClient ? "Nombre" : "Actividad", isDark),
            const SizedBox(height: 10),
            _dialogInput(t2, isClient ? "Recogida" : "Lugar", isDark),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("CANCELAR", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              if (t1.text.isEmpty) return;
              final db = await DatabaseHelper.instance.database;
              if (isClient) {
                await db.insert('clients', {
                  'tour_id': widget.tourId, 'name': t1.text, 'pickup_location': t2.text, 
                  'pickup_time': 'Pendiente', 'manual_added': 1, 'position': clients.length
                });
              } else {
                await db.insert('itinerary', {
                  'tour_id': widget.tourId, 'event_name': t1.text, 'event_location': t2.text, 
                  'event_time': 'Pendiente', 'position': itinerary.length
                });
              }
              Navigator.pop(ctx);
              _loadData();
            },
            child: const Text("GUARDAR", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Widget _dialogInput(TextEditingController c, String hint, bool isDark) {
    return TextField(
      controller: c,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: TextStyle(color: Colors.grey[500]),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[600]!)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF3F51B5))),
      ),
    );
  }

  void _confirmDelete(int id, bool isClient, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Eliminar"),
        content: Text("¿Borrar '$name'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("NO")),
          TextButton(
            onPressed: () async {
              final db = await DatabaseHelper.instance.database;
              await db.delete(isClient ? 'clients' : 'itinerary', where: 'id = ?', whereArgs: [id]);
              Navigator.pop(ctx);
              _loadData();
            },
            child: const Text("SÍ, BORRAR", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  void _pickTime(int id, bool isClient, bool isDark) async {
    final db = await DatabaseHelper.instance.database;
    var item = await db.query(isClient ? 'clients' : 'itinerary', where: 'id = ?', whereArgs: [id]);
    int h = 1, m = 0, p = 0;
    
    if (item.isNotEmpty) {
      String? t = isClient ? item.first['pickup_time'] as String? : item.first['event_time'] as String?;
      if (t != null && t != "Pendiente") {
        try {
          var parts = t.split(' ');
          var hm = parts[0].split(':');
          h = int.parse(hm[0]);
          m = int.parse(hm[1]);
          p = parts[1] == 'PM' ? 1 : 0;
        } catch (_) {}
      }
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (_) => Container(
        height: 300,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text("Seleccionar Hora", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : Colors.black)),
            Expanded(
              child: Row(
                children: [
                  _scrollCol(FixedExtentScrollController(initialItem: h-1), 12, (i)=>"${i+1}", (v)=>h=v+1, isDark),
                  _scrollCol(FixedExtentScrollController(initialItem: m~/5), 12, (i)=>(i*5).toString().padLeft(2,'0'), (v)=>m=v*5, isDark),
                  _scrollCol(FixedExtentScrollController(initialItem: p), 2, (i)=>i==0?"AM":"PM", (v)=>p=v, isDark),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: () async {
                  String time = "${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')} ${p==0?'AM':'PM'}";
                  await db.update(isClient ? 'clients' : 'itinerary', {isClient ? 'pickup_time' : 'event_time': time}, where: 'id = ?', whereArgs: [id]);
                  Navigator.pop(context);
                  _loadData();
                },
                child: const Text("CONFIRMAR HORA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _scrollCol(FixedExtentScrollController ctrl, int count, String Function(int) label, Function(int) onChange, bool isDark) {
    return Expanded(
      child: CupertinoPicker(
        scrollController: ctrl,
        itemExtent: 40,
        onSelectedItemChanged: onChange,
        children: List.generate(count, (i) => Center(child: Text(label(i), style: TextStyle(color: isDark ? Colors.white : Colors.black)))),
      ),
    );
  }
}