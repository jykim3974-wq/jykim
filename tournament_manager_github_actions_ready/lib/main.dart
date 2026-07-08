import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as ex;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

void main() => runApp(const TournamentApp());

class TournamentApp extends StatelessWidget {
  const TournamentApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '대회운영 앱',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
    home: const HomePage(),
  );
}

class PlayerStat {
  int index;
  String name;
  int wins;
  double total;
  int rank;
  PlayerStat(this.index, this.name, this.wins, this.total, [this.rank = 0]);
}

class Db {
  static Database? _db;
  static Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    _db = await openDatabase(
      p.join(dir.path, 'tournament_history.db'),
      version: 1,
      onCreate: (d, v) async {
        await d.execute('CREATE TABLE history(id INTEGER PRIMARY KEY AUTOINCREMENT, gameNo TEXT, date TEXT, eventName TEXT, winner TEXT, runnerUp TEXT, jsonData TEXT, createdAt TEXT)');
      },
    );
    return _db!;
  }

  static Future<void> save(Map<String, dynamic> data) async {
    final d = await db;
    await d.insert('history', {
      'gameNo': data['gameNo'],
      'date': data['date'],
      'eventName': data['eventName'],
      'winner': data['winner'],
      'runnerUp': data['runnerUp'],
      'jsonData': jsonEncode(data),
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, Object?>>> search(String q) async {
    final d = await db;
    if (q.trim().isEmpty) return d.query('history', orderBy: 'id DESC', limit: 100);
    final like = '%${q.trim()}%';
    return d.query('history',
      where: 'gameNo LIKE ? OR date LIKE ? OR eventName LIKE ? OR winner LIKE ? OR runnerUp LIKE ?',
      whereArgs: [like, like, like, like, like],
      orderBy: 'id DESC',
      limit: 100,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final dateC = TextEditingController();
  final gameNoC = TextEditingController();
  final startC = TextEditingController(text: '09:00');
  final endC = TextEditingController(text: '18:00');
  final refereeC = TextEditingController();
  final countC = TextEditingController(text: '8');

  String eventName = '탁구';
  List<TextEditingController> players = [];
  List<List<TextEditingController?>> scores = [];
  List<PlayerStat> stats = [];

  @override
  void initState() {
    super.initState();
    dateC.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    gameNoC.text = 'G${DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())}';
    makePlayers();
  }

  List<String> get names => players.map((e) => e.text.trim().isEmpty ? '참가자' : e.text.trim()).toList();

  void makePlayers() {
    final n = (int.tryParse(countC.text) ?? 8).clamp(2, 64);
    players = List.generate(n, (i) => TextEditingController(text: '참가자${i + 1}'));
    makeBoard();
  }

  void makeBoard() {
    final n = players.length;
    scores = List.generate(n, (r) => List.generate(n, (c) => r == c ? null : TextEditingController()));
    updateRanking();
  }

  double? score(int r, int c) {
    final t = scores[r][c]?.text.trim() ?? '';
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  void updateRanking() {
    final n = names.length;
    final list = <PlayerStat>[];
    for (int r = 0; r < n; r++) {
      int wins = 0;
      double total = 0;
      for (int c = 0; c < n; c++) {
        if (r == c) continue;
        final my = score(r, c);
        final op = score(c, r);
        if (my != null) total += my;
        if (my != null && op != null && my > op) wins++;
      }
      list.add(PlayerStat(r, names[r], wins, total));
    }

    final ranked = [...list]..sort((a, b) {
      final w = b.wins.compareTo(a.wins);
      if (w != 0) return w;
      final t = b.total.compareTo(a.total);
      if (t != 0) return t;
      return a.name.compareTo(b.name);
    });

    int rank = 0;
    int? lastWins;
    double? lastTotal;
    for (int i = 0; i < ranked.length; i++) {
      final s = ranked[i];
      if (s.wins != lastWins || s.total != lastTotal) {
        rank = i + 1;
        lastWins = s.wins;
        lastTotal = s.total;
      }
      list[s.index].rank = rank;
    }
    setState(() => stats = list);
  }

  List<PlayerStat> get ranked => [...stats]..sort((a, b) => a.rank.compareTo(b.rank));
  String get winner => ranked.isEmpty ? '-' : ranked.first.name;
  String get runnerUp => ranked.length < 2 ? '-' : ranked[1].name;

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(dateC.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => dateC.text = DateFormat('yyyy-MM-dd').format(d));
  }

  Map<String, dynamic> data() => {
    'date': dateC.text,
    'gameNo': gameNoC.text,
    'start': startC.text,
    'end': endC.text,
    'eventName': eventName,
    'referee': refereeC.text,
    'players': names,
    'scores': List.generate(names.length, (r) => List.generate(names.length, (c) => r == c ? 'X' : scores[r][c]?.text ?? '')),
    'winner': winner,
    'runnerUp': runnerUp,
  };

  List<List<dynamic>> resultRows() {
    final rows = <List<dynamic>>[
      ['순위', '번호', '이름', '승수', '총점', ...names]
    ];
    for (final s in stats) {
      rows.add([
        s.rank, s.index + 1, s.name, s.wins,
        s.total == s.total.roundToDouble() ? s.total.toInt() : s.total,
        ...List.generate(names.length, (c) => s.index == c ? 'X' : scores[s.index][c]?.text ?? '')
      ]);
    }
    return rows;
  }

  Future<Directory> outDir() async {
    if (Platform.isAndroid) {
      final d = Directory('/storage/emulated/0/Download');
      if (await d.exists()) return d;
    }
    return getApplicationDocumentsDirectory();
  }

  Future<void> saveHistory() async {
    updateRanking();
    await Db.save(data());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('경기 이력 저장 완료')));
  }

  Future<void> exportCsv() async {
    updateRanking();
    final rows = [
      ['날짜', dateC.text], ['경기번호', gameNoC.text], ['시작시간', startC.text], ['종료시간', endC.text],
      ['종목', eventName], ['심판', refereeC.text], ['우승', winner], ['준우승', runnerUp], [],
      ...resultRows(),
    ];
    final dir = await outDir();
    final f = File(p.join(dir.path, 'tournament_${gameNoC.text}.csv'));
    await f.writeAsString(const ListToCsvConverter().convert(rows), encoding: utf8);
    await Share.shareXFiles([XFile(f.path)]);
  }

  Future<void> exportExcel() async {
    updateRanking();
    final excel = ex.Excel.createExcel();
    final sheet = excel['결과'];
    final rows = [
      ['경기 결과 보고서'], [],
      ['날짜', dateC.text], ['경기번호', gameNoC.text], ['시작시간', startC.text], ['종료시간', endC.text],
      ['종목', eventName], ['심판', refereeC.text], ['우승', winner], ['준우승', runnerUp], [],
      ...resultRows(),
    ];
    for (final row in rows) {
      sheet.appendRow(row.map((v) => ex.TextCellValue(v.toString())).toList());
    }
    final bytes = excel.encode();
    if (bytes == null) return;
    final dir = await outDir();
    final f = File(p.join(dir.path, 'tournament_${gameNoC.text}.xlsx'));
    await f.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path)]);
  }

  Future<void> exportPdf() async {
    updateRanking();
    final fontData = await rootBundle.load('assets/fonts/NanumGothic-Regular.ttf');
    final font = pw.Font.ttf(fontData);
    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      theme: pw.ThemeData.withFont(base: font, bold: font),
      build: (_) => [
        pw.Center(child: pw.Text('경기 결과 보고서', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 10),
        pw.Table.fromTextArray(data: [
          ['날짜', dateC.text], ['경기번호', gameNoC.text], ['시작시간', startC.text], ['종료시간', endC.text],
          ['종목', eventName], ['심판', refereeC.text], ['우승', winner], ['준우승', runnerUp],
        ], cellAlignment: pw.Alignment.center),
        pw.SizedBox(height: 14),
        pw.Table.fromTextArray(
          data: resultRows().map((r) => r.map((e) => e.toString()).toList()).toList(),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellStyle: const pw.TextStyle(fontSize: 8),
          cellAlignment: pw.Alignment.center,
        ),
      ],
    ));
    await Printing.sharePdf(bytes: await pdf.save(), filename: 'tournament_${gameNoC.text}.pdf');
  }

  void loadJson(String jsonText) {
    final m = jsonDecode(jsonText);
    dateC.text = m['date'] ?? '';
    gameNoC.text = m['gameNo'] ?? '';
    startC.text = m['start'] ?? '';
    endC.text = m['end'] ?? '';
    eventName = m['eventName'] ?? '탁구';
    refereeC.text = m['referee'] ?? '';
    final ps = (m['players'] as List).map((e) => e.toString()).toList();
    countC.text = ps.length.toString();
    players = ps.map((e) => TextEditingController(text: e)).toList();
    makeBoard();
    final ss = m['scores'] as List;
    for (int r = 0; r < ps.length; r++) {
      for (int c = 0; c < ps.length; c++) {
        if (r != c) scores[r][c]?.text = ss[r][c].toString() == 'X' ? '' : ss[r][c].toString();
      }
    }
    updateRanking();
  }

  @override
  Widget build(BuildContext context) {
    final n = players.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('대회운영 앱'),
        actions: [
          IconButton(icon: const Icon(Icons.history), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HistoryPage(onLoad: loadJson)))),
          IconButton(icon: const Icon(Icons.save), onPressed: saveHistory),
        ],
      ),
      body: Column(children: [
        infoPanel(),
        Row(children: [
          Expanded(child: Card(child: ListTile(title: const Text('우승'), subtitle: Text(winner)))),
          Expanded(child: Card(child: ListTile(title: const Text('준우승'), subtitle: Text(runnerUp)))),
        ]),
        SizedBox(height: 110, child: Card(child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: players.length,
          itemBuilder: (_, i) => SizedBox(width: 145, child: Padding(
            padding: const EdgeInsets.all(6),
            child: TextField(controller: players[i], decoration: InputDecoration(labelText: '${i + 1}번', border: const OutlineInputBorder()), onChanged: (_) => updateRanking()),
          )),
        ))),
        Expanded(child: scoreBoard(n)),
      ]),
      bottomNavigationBar: SafeArea(child: Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(spacing: 8, children: [
          FilledButton.icon(onPressed: exportPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('PDF')),
          FilledButton.icon(onPressed: exportExcel, icon: const Icon(Icons.table_chart), label: const Text('Excel')),
          FilledButton.icon(onPressed: exportCsv, icon: const Icon(Icons.description), label: const Text('CSV')),
          OutlinedButton.icon(onPressed: saveHistory, icon: const Icon(Icons.save), label: const Text('이력 저장')),
        ]),
      )),
    );
  }

  Widget infoPanel() => Card(
    margin: const EdgeInsets.all(8),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        field('날짜', dateC, 140, readOnly: true, onTap: pickDate),
        field('경기번호', gameNoC, 190),
        field('시작', startC, 90),
        field('종료', endC, 90),
        SizedBox(width: 140, child: DropdownButtonFormField<String>(
          value: eventName,
          decoration: const InputDecoration(labelText: '종목', border: OutlineInputBorder()),
          items: ['탁구','배드민턴','당구','테니스','축구','농구','기타'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (v) => setState(() => eventName = v ?? '탁구'),
        )),
        field('심판', refereeC, 120),
        field('참가자 수', countC, 110, keyboardType: TextInputType.number),
        FilledButton(onPressed: () => setState(makePlayers), child: const Text('참가자 생성')),
        FilledButton(onPressed: () => setState(makeBoard), child: const Text('점수판 생성')),
      ]),
    ),
  );

  Widget scoreBoard(int n) => Card(
    margin: const EdgeInsets.all(8),
    child: InteractiveViewer(
      constrained: false,
      minScale: 0.6,
      maxScale: 2.5,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.grey.shade200),
            columns: [
              const DataColumn(label: Text('순위')),
              const DataColumn(label: Text('번호')),
              const DataColumn(label: Text('이름')),
              const DataColumn(label: Text('승수')),
              const DataColumn(label: Text('총점')),
              ...List.generate(n, (i) => DataColumn(label: Text(names[i]))),
            ],
            rows: List.generate(n, (r) {
              final s = stats.firstWhere((x) => x.index == r, orElse: () => PlayerStat(r, names[r], 0, 0));
              return DataRow(cells: [
                DataCell(Text('${s.rank}')),
                DataCell(Text('${r + 1}')),
                DataCell(Text(names[r])),
                DataCell(Text('${s.wins}')),
                DataCell(Text(s.total == s.total.roundToDouble() ? '${s.total.toInt()}' : '${s.total}')),
                ...List.generate(n, (c) => r == c ? const DataCell(Text('X')) : DataCell(SizedBox(width: 60, child: TextField(
                  controller: scores[r][c],
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                  onChanged: (_) => updateRanking(),
                )))),
              ]);
            }),
          ),
        ),
      ),
    ),
  );

  Widget field(String label, TextEditingController c, double width, {bool readOnly = false, VoidCallback? onTap, TextInputType? keyboardType}) => SizedBox(
    width: width,
    child: TextField(controller: c, readOnly: readOnly, onTap: onTap, keyboardType: keyboardType, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
  );
}

class HistoryPage extends StatefulWidget {
  final void Function(String jsonText) onLoad;
  const HistoryPage({super.key, required this.onLoad});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final q = TextEditingController();
  List<Map<String, Object?>> items = [];

  @override
  void initState() {
    super.initState();
    search();
  }

  Future<void> search() async {
    final r = await Db.search(q.text);
    setState(() => items = r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('경기 이력 검색')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(8), child: TextField(
        controller: q,
        decoration: InputDecoration(labelText: '날짜 / 경기번호 / 종목 / 우승자 검색', border: const OutlineInputBorder(), suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: search)),
        onSubmitted: (_) => search(),
      )),
      Expanded(child: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final item = items[i];
          return ListTile(
            title: Text('${item['date']}  ${item['eventName']}'),
            subtitle: Text('경기번호: ${item['gameNo']}\n우승: ${item['winner']} / 준우승: ${item['runnerUp']}'),
            isThreeLine: true,
            onTap: () {
              widget.onLoad(item['jsonData'].toString());
              Navigator.pop(context);
            },
          );
        },
      )),
    ]),
  );
}