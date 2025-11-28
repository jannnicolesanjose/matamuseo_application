import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;

class MuseoMapScreen extends StatefulWidget {
  const MuseoMapScreen({super.key});

  @override
  State<MuseoMapScreen> createState() => _MuseoMapScreenState();
}

class _MuseoMapScreenState extends State<MuseoMapScreen> {
  int _currentFloor = 1;
  double _rotationAngle = 0.0;
  bool _isFullscreen = false;

  // Existing state for floor filtering (0=All, 1=1st Floor, 2=2nd Floor)
  int _floorFilter = 0;

  // NEW: State for detectability filtering (0=All, 1=Detectable/Green, 2=Not Detectable/Red)
  int _detectabilityFilter = 0;

  // NEW: List of items for the dropdown
  final List<Map<String, dynamic>> _detectabilityOptions = [
    {'value': 0, 'label': 'All Status', 'color': Colors.white},
    {'value': 1, 'label': 'Detectable', 'color': Colors.green},
    {'value': 2, 'label': 'Not Detectable', 'color': Colors.red},
  ];

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _setFloor(int floor) {
    setState(() {
      _currentFloor = floor;
    });
  }

  void _rotateMap() {
    setState(() {
      _rotationAngle = (_rotationAngle + 90) % 360;
    });
  }

  void _toggleFullscreen() {
    setState(() {
      _isFullscreen = !_isFullscreen;
    });
  }

  // --- MARKER DATA STRUCTURE (UPDATED WITH "color" KEY) ---
  final List<Map<String, dynamic>> allRelicMarkers = [
    {"label": "Carroza", "floor": 1, "x": 0.12, "y": 0.55, "asset": "assets/relics_images/official_relics/zaguan_carozzafloat.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Hat and Cane Rack", "floor": 1, "x": 0.38, "y": 0.38, "asset": "assets/relics_images/official_relics/stairs_hatrack.jpg", "room": "Stairscase", "color": "Green"},
    {"label": "Baston", "floor": 1, "x": 0.48, "y": 0.38, "asset": "assets/relics_images/stairs_baston2.jpg", "room": "Stairscase", "color": "Green"},
    {"label": "Table", "floor": 1, "x": 0.43, "y": 0.53, "asset": "assets/relics_images/official_relics/tablezaguan.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Burial Jars", "floor": 1, "x": 0.50, "y": 0.65, "asset": "assets/relics_images/official_relics/vasezaguan_group1.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Kalesa", "floor": 1, "x": 0.45, "y": 0.78, "asset": "assets/relics_images/kalesazaguanHD.JPG", "room": "Entrada Mayor Room(Ground Floor)", "color": "Green"},
    {"label": "Zaguan Stage", "floor": 1, "x": 0.66, "y": 0.57, "asset": "assets/relics_images/stagezaguanSD.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Red"},
    {"label": "Altar Table with Santo Sculptures (2)", "floor": 1, "x": 0.51, "y": 0.90, "asset": "assets/relics_images/santozaguan2_groupHD.JPG", "room": "Galleria Guevara Room", "color": "Green"},
    {"label": "Aparador", "floor": 1, "x": 0.65, "y": 0.90, "asset": "assets/relics_images/official_relics/santozaguan5_closet.JPG", "room": "Galleria Guevara Room", "color": "Green"},
    {"label": "Display Cabinet (Jewelries)", "floor": 1, "x": 0.53, "y": 0.82, "asset": "assets/relics_images/official_relics/jewelries.jpg", "room": "Galleria Guevara Room", "color": "Green"},
    {"label": "Baro't Saya (with panuelo)", "floor": 1, "x": 0.58, "y": 0.82, "asset": "assets/relics_images/santozaguan9_filipiniana_dressHDSD.JPG", "room": "Galleria Guevara Room", "color": "Green"},
    {"label": "Blue Baro't Saya (with panuelo)", "floor": 1, "x": 0.57, "y": 0.72, "asset": "assets/relics_images/santozaguan10_filipiniana_bluedressHDSD.JPG", "room": "Galleria Guevara Room", "color": "Green"},
    {"label": "Display Cabinet (Anting-anting)", "floor": 1, "x": 0.65, "y": 0.72, "asset": "assets/relics_images/official_relics/santozaguan_anting-anting.jpg", "room": "Galleria Guevara Room", "color": "Green"},
    {"label": "Calvary Scene (Relleve)", "floor": 1, "x": 0.65, "y": 0.79, "asset": "assets/relics_images/santozaguan13_wallgroup2.JPG", "room": "Galleria Guevara Room", "color": "Red"},
    {"label": "Wooden Altar Piece", "floor": 1, "x": 0.58, "y": 0.91, "asset": "assets/relics_images/official_relics/santozaguan6_santocloset.JPG", "room": "Galleria Guevara Room", "color": "Green"},

    // 2nd Floor Markers (PLOTTABLE - color: Green)
    {"label": "Sala Principal (Living Area)", "floor": 2, "x": 0.30, "y": 0.78, "asset": "assets/relics_images/2ndfloor_livingarea_left.jpg", "room": "Sala Principal Room", "color": "Green"},
    {"label": "Sala Principal (Living Area)", "floor": 2, "x": 0.60, "y": 0.78, "asset": "assets/relics_images/2ndfloor_livingarea_right.jpg", "room": "Sala Principal Room", "color": "Green"},
    {"label": "Sala Principal (Living Area)", "floor": 2, "x": 0.43, "y": 0.78, "asset": "assets/relics_images/2ndfloor_livingarea4.jpg", "room": "Sala Principal Room", "color": "Green"},
    {"label": "Mariposa Chair", "floor": 2, "x": 0.54, "y": 0.72, "asset": "assets/relics_images/2ndfloor_livingarea_mariposachair.jpg", "room": "Sala Principal Room", "color": "Red"},
    {"label": "Door Panel (Narra)", "floor": 2, "x": 0.54, "y": 0.87, "asset": "assets/relics_images/official_relics/2ndfloor_nara_door.jpg", "room": "Sala Principal Room", "color": "Green"},
    {"label": "St. Joseph on Andas", "floor": 2, "x": 0.16, "y": 0.50, "asset": "assets/relics_images/2ndfloor_santoroom_headlessHD.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Our Lady of the Holy Rosary", "floor": 2, "x": 0.05, "y": 0.50, "asset": "assets/relics_images/2ndfloor_santoroom_stainedglassHD.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Religious Painting 1", "floor": 2, "x": 0.08, "y": 0.67, "asset": "assets/relics_images/2ndfloor_santopainting.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Religious Painting 2", "floor": 2, "x": 0.17, "y": 0.67, "asset": "assets/relics_images/2ndfloor_santopainting2.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Dalmatica & Sobrepeliz", "floor": 2, "x": 0.13, "y": 0.54, "asset": "assets/relics_images/official_relics/2ndfloor_santoroom_santoboy.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Altar", "floor": 2, "x": 0.08, "y": 0.57, "asset": "assets/relics_images/2ndfloor_santoroom_shrineHD.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Santo Body", "floor": 2, "x": 0.13, "y": 0.63, "asset": "assets/relics_images/official_relics/2ndfloor_santoroom_mamamary.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Capiz Bintana", "floor": 2, "x": 0.45, "y": 0.25, "asset": "assets/relics_images/2ndfloor_window1.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Side Table", "floor": 2, "x": 0.52, "y": 0.41, "asset": "assets/relics_images/official_relics/2ndfloor_table3.jpg", "room": "Volada Room", "color": "Red"},
    {"label": "Despacho", "floor": 2, "x": 0.28, "y": 0.35, "asset": "assets/relics_images/2ndfloor_studyroom.jpg", "room": "Despacho Room", "color": "Green"},
    {"label": "Servicio", "floor": 2, "x": 0.10, "y": 0.45, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_arinola.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Crib", "floor": 2, "x": 0.15, "y": 0.41, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_crib.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Pillow Rack", "floor": 2, "x": 0.06, "y": 0.37, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_pillowrack.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Chest", "floor": 2, "x": 0.17, "y": 0.33, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_storagebox2.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Contemporary Bed", "floor": 2, "x": 0.10, "y": 0.30, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_bed1.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Sala Centro (Living Room)", "floor": 2, "x": 0.43, "y": 0.56, "asset": "assets/relics_images/2ndfloor_livingarea2.jpg", "room": "Caida", "color": "Green"},
    {"label": "Wooden Callado", "floor": 2, "x": 0.39, "y": 0.30, "asset": "assets/relics_images/official_relics/2ndfloor_callado.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Crystal Chandelier", "floor": 2, "x": 0.39, "y": 0.61, "asset": "assets/relics_images/official_relics/2ndfloor_livingarea_chandelier.jpg", "room": "Caida", "color": "Green"},
    {"label": "Lounging Chair", "floor": 2, "x": 0.35, "y": 0.55, "asset": "assets/relics_images/livingarea_chair.jpg", "room": "Caida", "color": "Green"},
    {"label": "Clock", "floor": 2, "x": 0.53, "y": 0.62, "asset": "assets/relics_images/2ndfloor_clockHD.jpg", "room": "Caida", "color": "Green"},
    {"label": "Comedor (Dining Area)", "floor": 2, "x": 0.75, "y": 0.80, "asset": "assets/relics_images/2ndfloor_diningarea.jpg", "room": "Comedor Room", "color": "Green"},
    {"label": "Punkah", "floor": 2, "x": 0.75, "y": 0.65, "asset": "assets/relics_images/2ndfloor_diningarea_fan.jpg", "room": "Comedor Room", "color": "Green"},
    {"label": "Silla Perezosa (Lazy Chair)", "floor": 2, "x": 0.82, "y": 0.55, "asset": "assets/relics_images/2ndfloor_diningarea_chair.jpg", "room": "Comedor Room", "color": "Green"},
    {"label": "Dinnerwares Cabinet", "floor": 2, "x": 0.75, "y": 0.90, "asset": "assets/relics_images/2ndfloor_diningarea_group1.jpg", "room": "Comedor Room", "color": "Green"}, //fix mark
    {"label": "Bentwood Wash Stand", "floor": 2, "x": 0.82, "y": 0.85, "asset": "assets/relics_images/official_relics/2ndfloor_diningarea_washstand.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Quern-stone", "floor": 2, "x": 0.80, "y": 0.45, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_stonegrinder1.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Cookie Mold", "floor": 2, "x": 0.72, "y": 0.37, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_sannicolas.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Four-poster Bed (Peacock)", "floor": 2, "x": 0.07, "y": 0.85, "asset": "assets/relics_images/official_relics/2ndfloor_pinkroom_bed1.jpg", "room": "Pink Room (Cuarto)", "color": "Green"},
    {"label": "Figurine", "floor": 2, "x": 0.06, "y": 0.75, "asset": "assets/relics_images/official_relics/2ndfloor_pinkroom_woman.jpg", "room": "Pink Room (Cuarto)", "color": "Green"},
    {"label": "Round Table & Table Cloth", "floor": 2, "x": 0.12, "y": 0.76, "asset": "assets/relics_images/official_relics/2ndfloor_pinkroom_table1.jpg", "room": "Pink Room (Cuarto)", "color": "Green"},
    {"label": "Clay & Glass Bottles", "floor": 2, "x": 0.80, "y": 0.31, "asset": "assets/relics_images/2ndfloor_kitchen_bottle.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Yoke", "floor": 2, "x": 0.85, "y": 0.35, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_kalabawtool.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Sungkaan", "floor": 2, "x": 0.76, "y": 0.33, "asset": "assets/relics_images/2ndfloor_kitchen_sungkaHD.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Prensa de Uling", "floor": 2, "x": 0.85, "y": 0.45, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_iron.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Coconut Grater", "floor": 2, "x": 0.67, "y": 0.40, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_kudkuran.jpg", "room": "Cocina Room", "color": "Green"},


    // --- 1st Floor ---
    {"label": "Caretela", "floor": 1, "asset": "assets/relics_images/kalesazaguan_1.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Caretela 2", "floor": 1, "asset": "assets/relics_images/kalesazaguan_2.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Mater Dolorosa (Our Lady of Sorrows) (Santo Virgin)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_1.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Madonna and Child (Santo Virgin)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_2.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Madonna and Child (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_3.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Immaculate Concepcion", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_4.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Nuestra Señora de los Remedios (Our Lady of the Remedies) (Santo Virgin | Primitive)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_5.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Virgin Mary (Santo Virgin | Light Wood)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_6.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Immaculate Concepcion (Santo)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_7.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Nuestra Señora de la Consolacion (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_8.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Anne (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_9.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Unidentified Saint", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_10.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Immaculate Concepcion (Relleve | Ancestral Molave Altar Piece)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_11.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint John (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_12.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Vincent Ferrer (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_13.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Santo Niño (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_14.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "San Roque (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_15.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Anthony of Padua (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_16.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "San Roque (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_17.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Blessed Virgin Mary (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_18.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Mater Dolorosa (Our Lady of Sorrows) (Santo)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_19.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Immaculate Concepcion (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_20.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Virgin Mary (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_21.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Vincent Ferrer (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_22.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Joseph (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_23.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "St. Augustine (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_24.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Anthony (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_25.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "San Roque (Icon)", "floor": 1, "asset": "assets/relics_images/santoindiv_26HDSD.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Mater Dolorosa (Our Lady of Sorrows) (Santo Virgin)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_27.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Immaculate Concepcion (Santo)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_28.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Christopher (Icon)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_29.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Holy Family (Icon)", "floor": 1, "asset": "assets/relics_images/santoindiv_30HDSD.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Nuestra Sra de Salvacion", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_wall1.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Sto. Niño (Relleve | Top Relic) and Saint Anthony of Padua (Relief | Bottom Relic)", "floor": 1, "asset": "assets/relics_images/santoindiv_wall2HDSD.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "La Purisima Conception (Immaculate Conception) (Relleve)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_wall3.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Virgin Mary (Relleve)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_wall4.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Crucifixion (Retable)", "floor": 1, "asset": "assets/relics_images/official_relics/santoindiv_wall5.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Anthony of Padua (Icon | Top Relic) and Cristo de la Pacencia (Relief | Bottom Relic)", "floor": 1, "asset": "assets/relics_images/santoindiv_wall6HDSD.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Unidentified Saint (Relleve | Top Relic) and Our Lady of Mount Carmel (Nuestra Señora del Carmen) (Relleve | Bottom Relic)", "floor": 1, "asset": "assets/relics_images/santoindiv_wall7HDSD.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Altar Table", "floor": 1, "asset": "assets/relics_images/official_relics/santozaguan11_bedsidetableHD.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "San Vicente Ferrer & Blessed Virgin Mary", "floor": 1, "asset": "assets/relics_images/santozaguan12_wallgroup1.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Saint Augustine & San Antonio", "floor": 1, "asset": "assets/relics_images/santozaguan14_wallgroup3.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Altar Table with Santo Sculptures (1)", "floor": 1, "asset": "assets/relics_images/santozaguan1_groupHD.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Altar Table with Santo Sculptures (3)", "floor": 1, "asset": "assets/relics_images/santozaguan3_groupHD.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Cabinet (Aparador) with Santo Sculptures (4)", "floor": 1, "asset": "assets/relics_images/official_relics/santozaguan4_group.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Cabinet", "floor": 1, "asset": "assets/relics_images/santozaguan7_santoclosetHDSD.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Wardrobe Cabinet", "floor": 1, "asset": "assets/relics_images/official_relics/santozaguan8_santocloset.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Baston", "floor": 1, "asset": "assets/relics_images/stairs_baston1.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Baston", "floor": 1, "asset": "assets/relics_images/stairs_baston3.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Baston", "floor": 1, "asset": "assets/relics_images/stairs_baston4.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Hat and Cane Rack", "floor": 1, "asset": "assets/relics_images/stairs_bastonsHDSD.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Salacot", "floor": 1, "asset": "assets/relics_images/stairs_hat1.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Salacot", "floor": 1, "asset": "assets/relics_images/stairs_hat2.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Salacot", "floor": 1, "asset": "assets/relics_images/stairs_hat3.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Salacot", "floor": 1, "asset": "assets/relics_images/stairs_hat4.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Wide Brimmed Hats", "floor": 1, "asset": "assets/relics_images/stairs_hatsHDSD.jpg", "room": "Stairs", "color": "Green"},
    {"label": "Burial Jars Set 2", "floor": 1, "asset": "assets/relics_images/official_relics/vasezaguan_group2.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Burial Jars Set 3", "floor": 1, "asset": "assets/relics_images/official_relics/vasezaguan_group3.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Limestone Jar (Burial Jar)", "floor": 1, "asset": "assets/relics_images/official_relics/vasezaguan_group4.JPG", "room": "Zaguan Room (Ground Floor)", "color": "Green"},
    {"label": "Display Cabinet (Anting-anting)", "floor": 1, "asset": "assets/relics_images/official_relics/santozaguan_anting-anting.jpg", "room": "Zaguan Room (Ground Floor)", "color": "Green"},

    // --- 2nd Floor ---
    {"label": "GBrass Pumpkin Garniture", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_ashtray.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Four-poster Ah Tay Bed with Canopy and Mosquietero Lace", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_bed2.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Four-poster Bed", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_bed3.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Storage Box 1-Chest", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_blueroom_storagebox1.jpg", "room": "Blue Room (Cuarto)", "color": "Green"},
    {"label": "Sconce", "floor": 2, "asset": "assets/relics_images/2ndfloor_diningarea_walllamp.jpg", "room": "Comedor Room", "color": "Green"},
    {"label": "Pitcher", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_diningarea_waterjug1.jpg", "room": "Comedor Room", "color": "Green"},
    {"label": "Pitcher", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_diningarea_waterjug2.jpg", "room": "Comedor Room", "color": "Green"},
    {"label": "Hamper", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_hallway_hamper.jpg", "room": "Hallway", "color": "Red"},
    {"label": "Lavador", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_hallway_washdish.jpg", "room": "Hallway", "color": "Green"},
    {"label": "Kitchen Area (General)", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_kitchenarea.jpg", "room": "Cocina Room", "color": "Red"},
    {"label": "Clay Burnay Jar", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_banga.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Rocking Crib", "floor": 2, "asset": "assets/relics_images/2ndfloor_kitchen_cribHD.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Prensa de Mano", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_prensademano.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Plancha Corona", "floor": 2, "asset": "assets/relics_images/2ndfloor_kitchen_planchacorona.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Pugon", "floor": 2, "asset": "assets/relics_images/2ndfloor_kitchen_pugonHD.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Gallinera Table", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_kitchen_table.jpg", "room": "Cocina Room", "color": "Red"},
    //{"label": "Living Area General 1", "floor": 2, "asset": "assets/relics_images/2ndfloor_livingarea1.jpg", "room": "Sala Principal Room", "color": "Red"},
    //{"label": "Living Area General 3", "floor": 2, "asset": "assets/relics_images/2ndfloor_livingarea3.jpg", "room": "Sala Principal Room", "color": "Red"},
    //{"label": "Living Area General 5", "floor": 2, "asset": "assets/relics_images/2ndfloor_livingarea5.jpg", "room": "Sala Principal Room", "color": "Red"},
    //{"label": "Living Area General 6", "floor": 2, "asset": "assets/relics_images/2ndfloor_livingarea6.jpg", "room": "Sala Principal Room", "color": "Red"},
    {"label": "Brass Table Lamp with Virina", "floor": 2, "asset": "assets/relics_images/2ndfloor_livingarea_lampHD.jpg", "room": "Sala Principal Room", "color": "Green"},
    {"label": "Cuarto de Senyorita (pink room)", "floor": 2, "asset": "assets/relics_images/2ndfloor_pinkroom.jpg", "room": "Pink Room (Cuarto)", "color": "Green"},
    {"label": "Four-poster Bed (Leaf and Vine)", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_pinkroom_bedroom2.jpg", "room": "Pink Room (Cuarto)", "color": "Green"},
    {"label": "Brass Table Lamp with Virina (Pink Room)", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_pinkroom_lamp.jpg", "room": "Pink Room (Cuarto)", "color": "Green"},
    {"label": "Oratorio Room General 1", "floor": 2, "asset": "assets/relics_images/2ndfloor_santoroom1.jpg", "room": "Oratorio Room", "color": "Red"},
    {"label": "Mannequin with Liturgical Vestments (Capa Fluvial, Stole, Dalmatica, and Sobrepeliz)", "floor": 2, "asset": "assets/relics_images/2ndfloor_santoroom4.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Santo Body", "floor": 2, "asset": "assets/relics_images/2ndfloor_santoroom5.jpg", "room": "Oratorio Room", "color": "Green"},
    {"label": "Shell", "floor": 2, "asset": "assets/relics_images/official_relics/2nddfloor_shell1.jpg", "room": "Pasilio Room", "color": "Red"},
    {"label": "Salacot", "floor": 2, "asset": "assets/relics_images/2ndfloor_studyroom_indiv1.jpg", "room": "Despacho Room", "color": "Green"},
    {"label": "Ash Tray", "floor": 2, "asset": "assets/relics_images/2ndfloor_studyroom_indiv2.jpg", "room": "Despacho Room", "color": "Green"},
    {"label": "Whip", "floor": 2, "asset": "assets/relics_images/2ndfloor_studyroom_indiv3.jpg", "room": "Despacho Room", "color": "Green"},
    {"label": "Side Table", "floor": 2, "asset": "assets/relics_images/2ndfloor_studyroom_table1.jpg", "room": "Despacho Room", "color": "Green"},
    {"label": "Round Table with Manton de Manila", "floor": 2, "asset": "assets/relics_images/2ndfloor_table1.jpg", "room": "Volada Room", "color": "Red"},
    {"label": "Round Table", "floor": 2, "asset": "assets/relics_images/2ndfloor_table2.jpg", "room": "Volada Room", "color": "Red"},
    {"label": "Altar Table", "floor": 2, "asset": "assets/relics_images/2ndfloor_table4.jpg", "room": "Volada Room", "color": "Red"},
    {"label": "Ceramic Plant Pot", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_vase1.jpg", "room": "Pasilio Room", "color": "Green"},
    {"label": "Celadon Plant Pot", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_vase2.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Marble", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_vase3.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Ceramic Plant Pot", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_vase4.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Plant Pot", "floor": 2, "asset": "assets/relics_images/2ndfloor_vase5.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Aluminum Cloche (Food Cover)", "floor": 2, "asset": "assets/relics_images/2ndfloor_diningarea_pot1.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Soup Tureen", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_diningarea__pot2.jpg", "room": "Volada Room", "color": "Green"},
    {"label": "Cocina (Kitchen)", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_kitchenarea.jpg", "room": "Cocina Room", "color": "Green"},
    {"label": "Tray", "floor": 2, "asset": "assets/relics_images/official_relics/2ndfloor_diningarea_plate1.jpg", "room": "Volada Room", "color": "Red"},
    //{"label": "Aluminum Cloche (Food Cover)", "floor": 2, "asset": "assets/relics_images/2ndfloor_diningarea_pot1.jpg", "room": "Volada Room", "color": "Green"},
  ];

  late final Map<int, List<Map<String, dynamic>>> floorMarkers = {
    1: allRelicMarkers.where((m) => m['floor'] == 1).toList(),
    2: allRelicMarkers.where((m) => m['floor'] == 2).toList(),
  };

  // --- Fullscreen Image Dialog
  void _showImageDialog(BuildContext context, String assetPath, String title) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Stack(
          children: [
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.9),
                padding: const EdgeInsets.all(20),
                child: InteractiveViewer(
                  // InteractiveViewer provides pinch-to-zoom and pan functionality
                  panEnabled: true,
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Center(
                    child: Image.asset(
                      assetPath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Text(
                            'Image load failed.',
                            style: TextStyle(color: Colors.white, fontSize: 18),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            // Title display (Centered and larger)
            Positioned(
              top: MediaQuery.of(context).padding.top + 20,
              left: 20,
              right: 20,
              child: Center( // Center the container horizontally
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    title,
                    textAlign: TextAlign.center, // Center the text within the container
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20, // Increased font size
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            // Close button
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 10,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.white.withOpacity(0.8),
                onPressed: () => Navigator.of(context).pop(),
                child: const Icon(Icons.close, color: Colors.black),
              ),
            ),
          ],
        );
      },
    );
  }

  // --- MAP ROTATION ---
  void _showMarkerDialog(Map<String, dynamic> marker, VoidCallback onClosed) {
    double visualCorrectionDegrees = 0.0;

    if (_rotationAngle == 90.0) {
      visualCorrectionDegrees = 90.0;
    } else if (_rotationAngle == 270.0) {
      visualCorrectionDegrees = -90.0;
    } else if (_rotationAngle == 180.0) {
      visualCorrectionDegrees = 180.0;
    }

    final double counterAngle = visualCorrectionDegrees * (math.pi / 180);

    // Determine color based on the "color" key
    final String colorName = marker['color'] as String? ?? 'Red';

    final Color relicNameColor = colorName == 'Green'
        ? Colors.green[800]!
        : Colors.red[800]!;

    showDialog(
      context: context,
      builder: (context) => Transform.rotate(
        angle: counterAngle,
        child: AlertDialog(
            title: Text(
              marker['label']!,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: relicNameColor,
              ),
              textAlign: TextAlign.center,
            ),
            contentPadding: const EdgeInsets.only(left: 10, right: 10, top: 10),

            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // --- Pinned Location Image (Tap to Zoom) ---
                  GestureDetector(
                    onTap: () {
                      _showImageDialog(context, marker['asset']!, marker['label']!);
                    },
                    child: Image.asset(
                      marker['asset']!,
                      width: 200,
                      height: 150,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 200,
                          height: 150, // Keep height consistent
                          color: Colors.grey[300],
                          child: const Center(child: Text('Image not found', textAlign: TextAlign.center)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tap image to zoom',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  // **UPDATED: Safely display the 'room' label**
                  Text(
                    marker['room'] as String? ?? 'Room info not specified',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    ' ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            actions: [
              TextButton(
                child: const Text('Close'),
                onPressed: () {
                  Navigator.of(context).pop();
                  onClosed(); // Execute the provided callback (which now handles restoration)
                },
              )
            ]
        ),
      ),
    );
  }

  // --- RELIC LIST (FIXED: Filter persistence after viewing an item) ---
  void _showRelicListDialog() {
    // We remove the unused reOpenRelicList here, as a custom one is created in onTap
    final Color headerColor = Colors.brown[600]!;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {

            // --- UPDATED FILTERING LOGIC ---
            final filteredRelics = allRelicMarkers.where((marker) {

              // 1. Filter by Floor
              bool floorMatch = true;
              if (_floorFilter != 0) {
                floorMatch = marker['floor'] == _floorFilter;
              }

              // 2. Filter by Detectability
              bool detectabilityMatch = true;
              if (_detectabilityFilter != 0) {
                final String colorName = marker['color'] as String? ?? 'Red';
                if (_detectabilityFilter == 1) { // Detectable/Green
                  detectabilityMatch = colorName == 'Green';
                } else if (_detectabilityFilter == 2) { // Not Detectable/Red
                  detectabilityMatch = colorName == 'Red';
                }
              }

              return floorMatch && detectabilityMatch;
            }).toList();

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              titlePadding: EdgeInsets.zero,
              contentPadding: EdgeInsets.zero,

              content: SizedBox(
                width: double.maxFinite,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.7,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(15),
                            topRight: Radius.circular(15),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Title Section
                              Container(
                                color: headerColor,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.list_alt, color: Colors.white),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'All Relics List',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // --- FILTER BUTTONS ---
                              Container(
                                color: headerColor,
                                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    // 1. Floor Filters (Wrapped in FittedBox, without Expanded)
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.start,
                                        children: [
                                          _buildFloorFilterButton(setDialogState, 0, 'All'),
                                          const SizedBox(width: 4),
                                          _buildFloorFilterButton(setDialogState, 1, '1F'),
                                          const SizedBox(width: 4),
                                          _buildFloorFilterButton(setDialogState, 2, '2F'),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    // 2. Detectability Filter (Dropdown - Constrained in a SizedBox)
                                    SizedBox(
                                      width: 150,
                                      child: _buildDetectabilityDropdown(setDialogState),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // --- RELICS LIST ---
                      Expanded(
                        child: ListView.builder(
                          itemCount: filteredRelics.length,
                          itemBuilder: (context, index) {
                            final marker = filteredRelics[index];

                            // Determine color based on the "color" key
                            final String colorName = marker['color'] as String? ?? 'Red';

                            final Color relicNameColor = colorName == 'Green'
                                ? Colors.green[800]!
                                : Colors.red[800]!;

                            final IconData detectionIcon = colorName == 'Green'
                                ? Icons.location_on
                                : Icons.location_off;

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: ListTile(
                                  onTap: () {
                                    // *** MODIFIED LOGIC FOR PERSISTENCE ***
                                    // 1. Save current filter states locally
                                    final int savedFloorFilter = _floorFilter;
                                    final int savedDetectabilityFilter = _detectabilityFilter;

                                    // 2. Close the current Relic List dialog
                                    // NOTE: We do NOT reset the state here, we only close the dialog.
                                    Navigator.of(context).pop();

                                    // 3. Define a new callback to restore filters and re-open the list
                                    VoidCallback restoreAndReOpen = () {
                                      // Restore the filters in the main State object
                                      setState(() {
                                        _floorFilter = savedFloorFilter;
                                        _detectabilityFilter = savedDetectabilityFilter;
                                      });
                                      // Re-open the list with the restored filters
                                      _showRelicListDialog();
                                    };

                                    // 4. Show the marker dialog with the restoration callback
                                    _showMarkerDialog(marker, restoreAndReOpen);
                                  },
                                  leading: GestureDetector( // --- LIST IMAGE (Tap to Zoom) ---
                                    onTap: () {
                                      // Call the main screen context to show the image dialog
                                      _showImageDialog(context, marker['asset']!, marker['label']!);
                                    },
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8.0),
                                      child: Image.asset(
                                        marker['asset']!,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            width: 50,
                                            height: 50,
                                            color: Colors.grey[300],
                                            child: const Icon(Icons.broken_image, size: 20, color: Colors.brown),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    marker['label']!,
                                    style: TextStyle(fontWeight: FontWeight.bold, color: relicNameColor),
                                  ),
                                  // **UPDATED: Added room to subtitle**
                                  subtitle: Text('Floor ${marker['floor']} - ${marker['room']}'),
                                  // **UPDATED: Added an icon to indicate detectability**
                                  trailing: Icon(detectionIcon, size: 20, color: relicNameColor),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    // Reset filter states only when the user explicitly closes the main list
                    setDialogState(() {
                      _floorFilter = 0;
                      _detectabilityFilter = 0;
                    });
                    Navigator.of(context).pop();
                  },
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- MODIFIED Filter buttons: Floor Filter (Uses _floorFilter) ---
  Widget _buildFloorFilterButton(StateSetter setDialogState, int filterValue, String text) {
    final bool isSelected = _floorFilter == filterValue;
    return ElevatedButton( // Kept as ElevatedButton for style consistency with the original code
      onPressed: () => setDialogState(() {
        _floorFilter = filterValue;
      }),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.white : Colors.brown[700],
        foregroundColor: isSelected ? Colors.brown[800] : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? Colors.brown[800]! : Colors.transparent,
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        elevation: isSelected ? 3 : 0,
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  // --- NEW Widget: Detectability Dropdown (FIXED: Overflow within Dropdown) ---
  Widget _buildDetectabilityDropdown(StateSetter setDialogState) {
    // Finds the current selection to determine the color/label to display
    final selectedOption = _detectabilityOptions.firstWhere((option) => option['value'] == _detectabilityFilter);

    return Container(
      // Ensure the container itself does not take excessive width
      constraints: const BoxConstraints(maxWidth: 150),
      // REMOVED horizontal padding here to reclaim the few pixels causing overflow
      // The inner Dropdown and its content will naturally space itself.
      padding: const EdgeInsets.symmetric(vertical: 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.brown[800]!, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _detectabilityFilter,
          icon: Icon(Icons.arrow_drop_down, color: Colors.brown[800]),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(10),
          isDense: true, // Make the dropdown more compact
          style: TextStyle(
            color: Colors.brown[800],
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          onChanged: (int? newValue) {
            if (newValue != null) {
              setDialogState(() {
                _detectabilityFilter = newValue;
              });
            }
          },
          items: _detectabilityOptions.map<DropdownMenuItem<int>>((Map<String, dynamic> option) {
            final optionColor = option['color'] as Color;
            return DropdownMenuItem<int>(
              value: option['value'] as int,
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 10,
                    color: optionColor == Colors.white ? Colors.brown[400] : optionColor, // Use brown for 'All Status' dot
                  ),
                  const SizedBox(width: 8),
                  Text(
                    option['label'] as String,
                    style: TextStyle(
                      color: Colors.brown[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          // Display the selected item with its dot color
          selectedItemBuilder: (BuildContext context) {
            return _detectabilityOptions.map<Widget>((Map<String, dynamic> option) {
              final isSelected = option['value'] == _detectabilityFilter;
              // If it's not the selected value, return an empty container.
              if (!isSelected) {
                return Container();
              }

              final displayColor = option['color'] as Color;

              // FIX: Wrapped the display row in FittedBox to handle potential overflow
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 10,
                        color: displayColor == Colors.white ? Colors.brown[400] : displayColor,
                      ),
                      const SizedBox(width: 5), // Reduced spacing slightly
                      Text(
                        option['label'] as String,
                        style: TextStyle(
                          color: Colors.brown[800],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList();
          },
        ),
      ),
    );
  }


  // --- BUILD MAP VIEW (MODIFIED to use Green/Red markers) ---
  Widget _buildMapView() {
    // Define the exact aspect ratios for both floors
    const double floor1AspectRatio = 1312.0 / 886.0;
    const double floor2AspectRatio = 1325.0 / 905.0;

    final double mapAspectRatio =
    _currentFloor == 1 ? floor1AspectRatio : floor2AspectRatio;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: InteractiveViewer(
        panEnabled: true,
        minScale: 0.5,
        maxScale: 4.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final containerWidth = constraints.maxWidth;
            final containerHeight = constraints.maxHeight;

            double renderedWidth;
            double renderedHeight;

            if (containerWidth / containerHeight > mapAspectRatio) {
              // Map is constrained by height, centered horizontally
              renderedHeight = containerHeight;
              renderedWidth = containerHeight * mapAspectRatio;
            } else {
              // Map is constrained by width, centered vertically
              renderedWidth = containerWidth;
              renderedHeight = containerWidth / mapAspectRatio;
            }

            final offsetX = (containerWidth - renderedWidth) / 2;
            final offsetY = (containerHeight - renderedHeight) / 2;

            return Transform.rotate(
              angle: _rotationAngle * (math.pi / 180),
              child: Stack(
                children: [
                  // The base map image using BoxFit.contain
                  Image.asset(
                    _currentFloor == 1
                        ? 'assets/museo_firstfloor.png'
                        : 'assets/museo_secondfloor.png',
                    fit: BoxFit.contain,
                    width: containerWidth,
                    height: containerHeight,
                  ),

                  // --- Map Markers (NOW COLOR-CODED) ---
                  ...floorMarkers[_currentFloor]!
                      .where((marker) => marker.containsKey('x') && marker.containsKey('y'))
                      .map((marker) {
                    final double markerRelativeX = marker['x'] as double;
                    final double markerRelativeY = marker['y'] as double;

                    final absoluteX = offsetX + (markerRelativeX * renderedWidth);
                    final absoluteY = offsetY + (markerRelativeY * renderedHeight);

                    // *** MODIFIED: Determine color for the map icon based on the relic data ***
                    final String colorName = marker['color'] as String? ?? 'Red';
                    final Color markerColor = colorName == 'Green' ? Colors.green[600]! : Colors.red;

                    return Positioned(
                      left: absoluteX - 15,
                      top: absoluteY - 15,
                      child: GestureDetector(
                        onTap: () => _showMarkerDialog(marker, () {}),
                        child: Icon(Icons.location_on,
                            color: markerColor, // <--- Using the dynamic color
                            size: 30),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // --- NEW: Map Legend Widget Method ---
  Widget _buildMapLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLegendItem(Colors.green[600]!, 'Detectable'),
        const SizedBox(width: 15),
        _buildLegendItem(Colors.red, 'Not Detectable'),
      ],
    );
  }

  // --- NEW: _buildLegendItem Helper Method ---
  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  // --- Custom button for Normal View controls ---
  Widget _buildControlButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    return Column(
      children: [
        FloatingActionButton(
          heroTag: label,
          mini: true,
          onPressed: onPressed,
          backgroundColor: backgroundColor ?? Colors.brown[400],
          child: Icon(icon, color: foregroundColor ?? Colors.white, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Colors.brown[700],
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // --- Custom Floor Button for Normal View controls ---
  Widget _buildFloorButton({required int floor, required String label}) {
    final bool isSelected = _currentFloor == floor;
    return Column(
      children: [
        FloatingActionButton(
          heroTag: label,
          mini: true,
          onPressed: () => _setFloor(floor),
          backgroundColor: isSelected ? Colors.brown[500] : Colors.brown[200],
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.brown[800],
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Floor $floor',
          style: TextStyle(
            fontSize: 12,
            color: isSelected ? Colors.brown[800] : Colors.brown[500],
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isFullscreen) {
      // --- TRUE FULLSCREEN MODE  ---
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: _buildMapView(),
              ),
            ),

            SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FloatingActionButton(
                          mini: true,
                          onPressed: _toggleFullscreen,
                          backgroundColor: Colors.brown[500],
                          child: const Icon(Icons.fullscreen_exit, color: Colors.white),
                        ),
                        const SizedBox(height: 10),
                        FloatingActionButton(
                          mini: true,
                          onPressed: _rotateMap,
                          backgroundColor: Colors.brown[400],
                          child: const Icon(Icons.rotate_right, color: Colors.white),
                        ),
                        const SizedBox(height: 10),
                        FloatingActionButton(
                          mini: true,
                          onPressed: () => _setFloor(_currentFloor == 1 ? 2 : 1),
                          backgroundColor: Colors.brown[300],
                          child: Text(
                            _currentFloor == 1 ? '2F' : '1F',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Floor $_currentFloor',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // --- NORMAL VIEW (MODIFIED to include legend) ---
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Expanded(
              child: _buildMapView(),
            ),
            const SizedBox(height: 10),
            Text(
              'Currently Viewing: Floor $_currentFloor',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.brown,
              ),
            ),
            const SizedBox(height: 10),

            // --- NEW: Map Legend (Visual Indication) ---
            _buildMapLegend(),

            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFloorButton(floor: 1, label: '1F'),
                _buildFloorButton(floor: 2, label: '2F'),
                _buildControlButton(
                  onPressed: _rotateMap,
                  icon: Icons.rotate_right,
                  label: "Rotate Map",
                  backgroundColor: Colors.brown[400],
                ),
                _buildControlButton(
                  onPressed: _toggleFullscreen,
                  icon: Icons.fullscreen,
                  label: "Map Fullscreen",
                  backgroundColor: Colors.brown[500],
                ),
                _buildControlButton(
                  onPressed: _showRelicListDialog,
                  icon: Icons.list_alt,
                  label: "Relic List",
                  backgroundColor: Colors.brown[300],
                ),
              ],
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}