import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

const bg = Color(0xFF070A0F), surface = Color(0xFF0E1420), card = Color(0xFF141C2E);
const orange = Color(0xFFFF681A), green = Color(0xFF10B981), amber = Color(0xFFF59E0B), red = Color(0xFFEF4444);
final money = NumberFormat('#,##0.###', 'fr_FR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final app = AppProvider();
  await app.initialize();
  runApp(ChangeNotifierProvider.value(value: app, child: const BatiManagerApp()));
}

class BatiManagerApp extends StatelessWidget {
  const BatiManagerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BatiManager', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: orange, surface: surface, error: red),
      appBarTheme: const AppBarTheme(backgroundColor: surface, foregroundColor: Colors.white, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF26334B))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF26334B))),
        labelStyle: const TextStyle(color: Color(0xFF94A3B8))),
      navigationBarTheme: const NavigationBarThemeData(backgroundColor: surface, indicatorColor: Color(0x33FF681A),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 10, fontWeight: FontWeight.w600))),
      cardTheme: CardThemeData(color: card, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Color(0xFF202D43)))),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: card)),
    home: Consumer<AppProvider>(builder: (_, a, __) => a.user == null ? const AuthScreen() : const MainShell()));
}

class Store {
  static Database? _db;
  static Future<Database> open() async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'batimanager.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, _) async {
      await db.execute('CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT, fullName TEXT NOT NULL, email TEXT UNIQUE NOT NULL, password TEXT NOT NULL)');
      await db.execute('CREATE TABLE projects(id TEXT PRIMARY KEY, name TEXT, location TEXT, client TEXT, budget REAL, startDate TEXT, deadline TEXT, progress REAL, penaltyPerDay REAL, materialsCost REAL, workersCost REAL, subcontractorsCost REAL, otherExpenses REAL, assignedWorkers TEXT)');
      await db.execute('CREATE TABLE stocks(id TEXT PRIMARY KEY, siteId TEXT, material TEXT, unit TEXT, initialQty REAL, consumedQty REAL, minThreshold REAL, unitPrice REAL)');
      await db.execute('CREATE TABLE workers(id TEXT PRIMARY KEY, name TEXT, role TEXT, siteId TEXT, payType TEXT, rate REAL, statusToday TEXT, todayTask TEXT, daysWorkedThisMonth INTEGER)');
      await db.execute('CREATE TABLE worker_journal(id INTEGER PRIMARY KEY AUTOINCREMENT, workerId TEXT, date TEXT, siteId TEXT, status TEXT, task TEXT, dayPay REAL)');
      await db.execute('CREATE TABLE invoices(id TEXT PRIMARY KEY, type TEXT, siteId TEXT, thirdParty TEXT, dueDate TEXT, amount REAL, status TEXT)');
      await db.execute('CREATE TABLE subcontractors(id TEXT PRIMARY KEY, name TEXT, lot TEXT, siteId TEXT, payMode TEXT, totalQty REAL, completedQty REAL, unitRate REAL, delayDaysTotal INTEGER, delayDaysLeft INTEGER, status TEXT)');
      await db.execute('CREATE TABLE stock_movements(id INTEGER PRIMARY KEY AUTOINCREMENT, stockId TEXT, kind TEXT, quantity REAL, note TEXT, createdAt TEXT)');
      await _seed(db);
    });
    return _db!;
  }

  static Future<void> _seed(Database db) async {
    final projects = [
      ['c1','Résidence Les Oliviers','Ariana Ville (Ennasr 2)','Société Immobilière El Amen',350000, '2026-04-15','2026-10-25',82,200,142000,48500,36000,12000,'w1,w4'],
      ['c2','Villa Moderne avec Piscine','La Marsa Cube','Dr. Mehdi Trabelsi',185000,'2026-07-01','2026-12-15',46,150,62000,24000,18500,5000,'w3,w6'],
      ['c3','Immeuble Commercial R+3','Sousse Corniche','Groupe Commercial Al Badr',520000,'2026-03-01','2027-01-30',68,350,198000,64000,52000,15000,'w2,w5']
    ];
    for (final x in projects) {
      await db.insert('projects', {'id':x[0],'name':x[1],'location':x[2],'client':x[3],'budget':x[4],'startDate':x[5],'deadline':x[6],'progress':x[7],'penaltyPerDay':x[8],'materialsCost':x[9],'workersCost':x[10],'subcontractorsCost':x[11],'otherExpenses':x[12],'assignedWorkers':x[13]});
    }
    final stocks = [
      ['s1','c1','Ciment CPJ 45 (Sacs 50kg)','Sacs',500,482,50,14.8],
      ['s2','c3','Acier Fer à Béton HA12','Tonnes',18,16.8,2.5,3100],
      ['s3','c1','Gravier Concassé 15/25','m³',90,76,20,48],
      ['s4','c2','Sable Lavé Oued Meliane','m³',60,26,15,38],
      ['s5','c1','Briques Rouges 12 Trous','Pièces',9000,6400,1500,1.15]
    ];
    for (final x in stocks) {
      await db.insert('stocks', {'id':x[0],'siteId':x[1],'material':x[2],'unit':x[3],'initialQty':x[4],'consumedQty':x[5],'minThreshold':x[6],'unitPrice':x[7]});
    }
    final workers = [
      ['w1','Ali Mansouri',"Maçon Chef d'Équipe",'c1','journalier',48,'present','Coulage poteaux RDC + Coffrage escalier',21],
      ['w2','Karim Ben Salah','Ferrailleur Qualifié','c3','journalier',42,'present','Façonnage acier HA12 pour radier général',22],
      ['w3','Tarek Nouira','Manœuvre / Aide-maçon','c2','journalier',30,'absent','Absent pour urgence familiale',18],
      ['w4','Bechir Dridi','Électricien Bâtiment','c1','mensuel',1150,'present','Tirage câbles colonnes montantes + gaines',22],
      ['w5','Mourad Sassi','Coffreur Bois / Métallique','c3','journalier',45,'present','Montage banches métalliques pour voile béton',20],
      ['w6','Hamza Bouazizi','Plombier Sanitaire','c2','journalier',44,'present','Passage conduites multicouche alimentation eau',19]
    ];
    for (final x in workers) {
      await db.insert('workers', {'id':x[0],'name':x[1],'role':x[2],'siteId':x[3],'payType':x[4],'rate':x[5],'statusToday':x[6],'todayTask':x[7],'daysWorkedThisMonth':x[8]});
    }
    final histories = [
      ['w1','2026-10-19','c1','present','Coulage poteaux RDC + Coffrage escalier',48],['w1','2026-10-18','c1','present','Montage murs en briques doubles cloisons',48],['w1','2026-10-17','c1','present','Ferraillage linteaux et chaînage haut',48],['w1','2026-10-16','c2','present','Renfort équipe maçonnerie clôture La Marsa',48],['w1','2026-10-15','c1','half','Réception béton toupie + vibration dalle',24],
      ['w2','2026-10-19','c3','present','Façonnage acier HA12 pour radier général',42],['w2','2026-10-18','c3','present','Ligature treillis soudé dalle haute',42],['w2','2026-10-17','c3','present','Découpe barres fer et montage étriers',42],
      ['w3','2026-10-19','c2','absent','Absent',0],['w3','2026-10-18','c2','present','Gâchage mortier et approvisionnement briques',30],['w3','2026-10-17','c2','present','Nettoyage chantier et déblaiement gravats',30],
      ['w4','2026-10-19','c1','present','Tirage câbles colonnes montantes + gaines',52],['w4','2026-10-18','c1','present','Pose tableaux divisionnaires étage 1',52],
      ['w5','2026-10-19','c3','present','Montage banches métalliques pour voile béton',45],['w5','2026-10-18','c3','present','Étaiement et calage poutres maîtresses',45],
      ['w6','2026-10-19','c2','present','Passage conduites multicouche alimentation eau',44]
    ];
    for (final h in histories) {
      await db.insert('worker_journal', {'workerId':h[0],'date':h[1],'siteId':h[2],'status':h[3],'task':h[4],'dayPay':h[5]});
    }
    final invoices = [
      ['FAC-2026-081','client','c1','Imm. El Amen (Situation n°3)','2026-10-30',85000,'paid'],
      ['FAC-2026-082','fournisseur','c1','Ciments de Bizerte','2026-10-22',7400,'pending'],
      ['FAC-2026-083','client','c2','Dr. Mehdi Trabelsi (Acompte 2)','2026-11-05',45000,'pending'],
      ['FAC-2026-084','fournisseur','c3','Comptoir Métallurgique Tunisien','2026-10-28',38500,'paid']
    ];
    for (final x in invoices) {
      await db.insert('invoices', {'id':x[0],'type':x[1],'siteId':x[2],'thirdParty':x[3],'dueDate':x[4],'amount':x[5],'status':x[6]});
    }
    final subs = [
      ['sub1','STE Faïence & Revêtements Kairouan','Pose Carrelage & Faïence Murale','c1','m2',480,395,19.5,25,5,'active'],
      ['sub2','Béton Industriel du Centre','Coulage Dalles & Béton Prêt','c3','m3',260,210,35,30,14,'active'],
      ['sub3','STE Alu-Tech Moderne','Menuiserie Aluminium & Double Vitrage','c2','forfait',1,0.65,18500,20,11,'active']
    ];
    for (final x in subs) {
      await db.insert('subcontractors', {'id':x[0],'name':x[1],'lot':x[2],'siteId':x[3],'payMode':x[4],'totalQty':x[5],'completedQty':x[6],'unitRate':x[7],'delayDaysTotal':x[8],'delayDaysLeft':x[9],'status':x[10]});
    }
  }
}

class AppProvider extends ChangeNotifier {
  Database? db;
  Map<String,Object?>? user;
  int tab = 0;
  List<Map<String,Object?>> projects=[], stocks=[], workers=[], invoices=[], subs=[], journal=[];
  bool loading = true;
  Future<void> initialize() async {
    db = await Store.open();
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('userId');
    if (id != null) {
      final rows = await db!.query('users', where:'id=?', whereArgs:[id]);
      if (rows.isNotEmpty) user = rows.first;
    }
    await refresh(); loading=false; notifyListeners();
  }
  Future<void> refresh() async {
    projects=await db!.query('projects',orderBy:'deadline ASC');
    stocks=await db!.query('stocks',orderBy:'material ASC');
    workers=await db!.query('workers',orderBy:'name ASC');
    invoices=await db!.query('invoices',orderBy:'id DESC');
    subs=await db!.query('subcontractors');
    journal=await db!.query('worker_journal',orderBy:'date DESC, id DESC');
    notifyListeners();
  }
  Future<String?> register(String name,String email,String password) async {
    try {
      final id=await db!.insert('users',{'fullName':name.trim(),'email':email.trim().toLowerCase(),'password':password});
      await _loginId(id); return null;
    } catch (_) { return 'Cette adresse e-mail est déjà utilisée.'; }
  }
  Future<String?> login(String email,String password) async {
    final rows=await db!.query('users',where:'email=? AND password=?',whereArgs:[email.trim().toLowerCase(),password]);
    if(rows.isEmpty) return 'E-mail ou mot de passe incorrect.';
    user=rows.first; final prefs=await SharedPreferences.getInstance(); await prefs.setInt('userId',user!['id'] as int); notifyListeners(); return null;
  }
  Future<void> _loginId(int id) async {
    user=(await db!.query('users',where:'id=?',whereArgs:[id])).first;
    final prefs=await SharedPreferences.getInstance(); await prefs.setInt('userId',id); notifyListeners();
  }
  void setTab(int index) { if (index < 0 || index >= 5 || tab == index) return; tab = index; notifyListeners(); }
  Future<void> logout() async { final prefs=await SharedPreferences.getInstance(); await prefs.remove('userId'); user=null; tab=0; notifyListeners(); }
  Future<void> save(String table, Map<String,Object?> values, {String? id}) async {
    if(id==null) { await db!.insert(table,values); }
    else { await db!.update(table,values,where:'id=?',whereArgs:[id]); }
    await refresh();
  }
  Future<void> remove(String table,String id) async { await db!.delete(table,where:'id=?',whereArgs:[id]); await refresh(); }
  Future<void> attendance(Map<String,Object?> w,String status,String task) async {
    final today=DateFormat('yyyy-MM-dd').format(DateTime.now());
    final pay=status=='present' ? (w['payType']=='mensuel'? (w['rate'] as num)/22 : w['rate']) : status=='half' ? (w['payType']=='mensuel'? (w['rate'] as num)/44 : (w['rate'] as num)/2) : 0;
    await db!.update('workers',{'statusToday':status,'todayTask':task},where:'id=?',whereArgs:[w['id']]);
    await db!.insert('worker_journal',{'workerId':w['id'],'date':today,'siteId':w['siteId'],'status':status,'task':task,'dayPay':pay});
    await refresh();
  }
  Future<void> stockMove(Map<String,Object?> s,double qty,bool incoming,String note) async {
    final current=(s['initialQty'] as num)-(s['consumedQty'] as num);
    final next=incoming ? current+qty : (current-qty).clamp(0,double.infinity);
    await db!.update('stocks',{'initialQty':next+(s['consumedQty'] as num)},where:'id=?',whereArgs:[s['id']]);
    await db!.insert('stock_movements',{'stockId':s['id'],'kind':incoming?'Entrée':'Consommation','quantity':qty,'note':note,'createdAt':DateTime.now().toIso8601String()});
    if(!incoming) await db!.update('stocks',{'consumedQty':(s['consumedQty'] as num)+qty},where:'id=?',whereArgs:[s['id']]);
    await refresh();
  }
}

String projectName(AppProvider a,Object? id) => a.projects.firstWhere((x)=>x['id']==id,orElse:()=>{})['name']?.toString() ?? 'Chantier supprimé';
String dt(num? n) => money.format(n ?? 0);
String deadlineLabel(String? value) {
  if(value==null) return '';
  final days=DateTime.parse(value).difference(DateTime.now()).inDays;
  return days<0 ? 'En retard de ${days.abs()} j' : days<=7 ? 'Critique (J - $days)' : '$days jours restants';
}
Color deadlineColor(String? value) {
  if(value==null) return green;
  final days=DateTime.parse(value).difference(DateTime.now()).inDays;
  return days<0 ? red : days<=7 ? amber : green;
}

class AuthScreen extends StatefulWidget { const AuthScreen({super.key}); @override State<AuthScreen> createState()=>_AuthScreenState(); }
class _AuthScreenState extends State<AuthScreen> {
  final name=TextEditingController(),email=TextEditingController(),password=TextEditingController();
  bool create=false,busy=false;
  @override void dispose(){name.dispose();email.dispose();password.dispose();super.dispose();}
  Future<void> submit() async {
    if(email.text.trim().isEmpty||password.text.isEmpty||(create&&name.text.trim().isEmpty)) return;
    setState(()=>busy=true);
    final a=context.read<AppProvider>();
    final error=create?await a.register(name.text,email.text,password.text):await a.login(email.text,password.text);
    if(mounted){setState(()=>busy=false);if(error!=null)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(error)));}
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(26),child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Container(width:64,height:64,alignment:Alignment.center,decoration:BoxDecoration(color:orange,borderRadius:BorderRadius.circular(18)),child:const Icon(Icons.home_work_rounded,size:34,color:Colors.white)),
    const SizedBox(height:18),const Text('BatiManager',textAlign:TextAlign.center,style:TextStyle(fontSize:28,fontWeight:FontWeight.w900)),
    const SizedBox(height:6),const Text('Gérez vos chantiers simplement.',textAlign:TextAlign.center,style:TextStyle(color:Color(0xFF94A3B8))),
    const SizedBox(height:32),
    if(create) ...[TextField(controller:name,decoration:const InputDecoration(labelText:'Nom complet',prefixIcon:Icon(Icons.person))),const SizedBox(height:12)],
    TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'E-mail',prefixIcon:Icon(Icons.email_outlined))),
    const SizedBox(height:12),TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Mot de passe',prefixIcon:Icon(Icons.lock_outline))),
    const SizedBox(height:20),FilledButton(onPressed:busy?null:submit,style:FilledButton.styleFrom(backgroundColor:orange,padding:const EdgeInsets.all(16)),child:Text(busy?'Veuillez patienter...':create?'Créer mon compte':'Se connecter')),
    TextButton(onPressed:()=>setState(()=>create=!create),child:Text(create?'J’ai déjà un compte':'Créer un compte'))
  ])))));
}

class MainShell extends StatelessWidget { const MainShell({super.key});
  static const labels=['Accueil','Chantiers','Stocks','Équipes','Factures'];
  static const icons=[Icons.grid_view_rounded,Icons.home_work_outlined,Icons.hexagon_outlined,Icons.groups_outlined,Icons.receipt_long_outlined];
  @override Widget build(BuildContext context)=>Consumer<AppProvider>(builder:(context,a,_)=>Scaffold(
    appBar:AppBar(toolbarHeight:68,title:Row(children:[Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:orange,borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.home_work_rounded,color:Colors.white)),const SizedBox(width:10),const Text('BatiManager',style:TextStyle(fontWeight:FontWeight.w800,fontSize:16))]),actions:[TextButton.icon(onPressed:a.logout,icon:const Icon(Icons.logout,size:16),label:const Text('Admin',style:TextStyle(fontSize:12))),const SizedBox(width:8)]),
    body:IndexedStack(index:a.tab,children:const [HomeScreen(),ProjectsScreen(),StocksScreen(),WorkersScreen(),InvoicesScreen()]),
    bottomNavigationBar:NavigationBar(selectedIndex:a.tab,onDestinationSelected:a.setTab,destinations:List.generate(5,(i)=>NavigationDestination(icon:Icon(icons[i]),selectedIcon:Icon(icons[i],color:orange),label:labels[i])))));
}

class Page extends StatelessWidget {
  final String title; final Widget child; final Widget? action;
  const Page({super.key,required this.title,required this.child,this.action});
  @override Widget build(BuildContext context)=>SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(18,16,18,24),children:[
    Row(children:[Expanded(child:Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17))),if(action!=null)action!]),const SizedBox(height:16),child]));
}
Widget addButton(String label,VoidCallback onTap)=>FilledButton.icon(onPressed:onTap,icon:const Icon(Icons.add,size:18),label:Text(label),style:FilledButton.styleFrom(backgroundColor:orange,visualDensity:VisualDensity.compact));
Widget section(String title,{Widget? trailing})=>Padding(padding:const EdgeInsets.only(bottom:10,top:4),child:Row(children:[Expanded(child:Text(title,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w800))),if(trailing!=null)trailing]));
Widget kpi(String title,String value,String note,Color color)=>Card(child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:Color(0xFF7890B0),fontSize:11)),const SizedBox(height:9),Text(value,style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:color)),const SizedBox(height:8),Container(height:5,decoration:BoxDecoration(color:color.withOpacity(.16),borderRadius:BorderRadius.circular(8)))])));
Widget badge(String text,Color color)=>Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),decoration:BoxDecoration(color:color.withOpacity(.14),borderRadius:BorderRadius.circular(7)),child:Text(text,style:TextStyle(color:color,fontSize:10,fontWeight:FontWeight.w800)));
Widget empty(String text)=>Padding(padding:const EdgeInsets.all(25),child:Center(child:Text(text,style:const TextStyle(color:Colors.white54))));

class HomeScreen extends StatelessWidget { const HomeScreen({super.key});
 @override Widget build(BuildContext context)=>Consumer<AppProvider>(builder:(context,a,_) {
  final alerts=a.stocks.where((s)=>(s['initialQty'] as num)-(s['consumedQty'] as num)<(s['minThreshold'] as num)).length;
  final totalProfit=a.projects.fold<num>(0,(sum,p)=>sum+(p['budget'] as num)-(p['materialsCost'] as num)-(p['workersCost'] as num)-(p['subcontractorsCost'] as num)-(p['otherExpenses'] as num));
  return Page(title:'Vue d’ensemble',action:badge('Admin',orange),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    if(alerts>0)Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:amber.withOpacity(.1),border:Border.all(color:amber.withOpacity(.35)),borderRadius:BorderRadius.circular(12)),child:Row(children:[const Icon(Icons.warning_amber,color:amber,size:18),const SizedBox(width:8),Expanded(child:Text('$alerts Alertes Stocks : seuil minimum atteint !',style:const TextStyle(color:amber,fontSize:12,fontWeight:FontWeight.w700)))])),
    const SizedBox(height:14),GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),mainAxisSpacing:8,crossAxisSpacing:8,childAspectRatio:1.7,children:[kpi('Chantiers','${a.projects.length}','En cours',Colors.white),kpi('Ouvriers','${a.workers.length}','Équipe active',orange),kpi('Marge nette','+${dt(totalProfit)} DT','Tous chantiers',green),kpi('Factures','${a.invoices.length}','${a.invoices.where((i)=>i['status']=='pending').length} en attente',amber)]),
    section('Chantiers en Cours (${a.projects.length})',trailing:TextButton(onPressed:()=>a.setTab(1),child:const Text('Voir tout'))),
    ...a.projects.map((p)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text('${p['name']}',style:const TextStyle(fontWeight:FontWeight.w800))),badge(deadlineLabel(p['deadline'] as String?),deadlineColor(p['deadline'] as String?))]),const SizedBox(height:5),Text('${p['location']}  •  ${(p['assignedWorkers'] as String).split(',').length} ouvrier(s)',style:const TextStyle(color:Color(0xFF7890B0),fontSize:11)),const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:(p['progress'] as num)/100,minHeight:6,backgroundColor:bg,color:orange)),const SizedBox(height:5),Text('Avancement : ${p['progress']}%',style:const TextStyle(color:Color(0xFF7890B0),fontSize:11))])))),
    section('Pointage & Tâches Ouvriers'),...a.workers.take(3).map((w)=>ListTile(contentPadding:EdgeInsets.zero,title:Text('${w['name']}',style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),subtitle:Text('${w['todayTask']}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xFF7890B0),fontSize:11)),trailing:badge(w['statusToday']=='present'?'P':w['statusToday']=='half'?'1/2':'A',w['statusToday']=='present'?green:w['statusToday']=='half'?amber:red))),
    section('Stocks Matériaux'),...a.stocks.map((s){final q=(s['initialQty'] as num)-(s['consumedQty'] as num);return ListTile(contentPadding:EdgeInsets.zero,title:Text('${s['material']}',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),subtitle:Text('${dt(q)} ${s['unit']}',style:TextStyle(color:q<(s['minThreshold'] as num)?red:green,fontSize:11)),trailing:badge(q<(s['minThreshold'] as num)?'Critique':'OK',q<(s['minThreshold'] as num)?red:green));})
  ]));});
}

Future<void> editDialog(BuildContext context,String title,List<FieldSpec> fields,Map<String,Object?>? initial,Future<void> Function(Map<String,Object?>) save) async {
 final ctrls=<String,TextEditingController>{};
 for(final f in fields){ctrls[f.key]=TextEditingController(text:initial?[f.key]?.toString()??f.initial??'');}
 await showDialog(context:context,builder:(ctx)=>AlertDialog(backgroundColor:card,title:Text(title),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:fields.map((f)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:ctrls[f.key],keyboardType:f.numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,decoration:InputDecoration(labelText:f.label),))).toList())),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Annuler')),FilledButton(onPressed:()async{final values=<String,Object?>{};for(final f in fields){final v=ctrls[f.key]!.text.trim();values[f.key]=f.numeric?(double.tryParse(v)??0):v;}await save(values);if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Enregistrer'))]));
 for(final c in ctrls.values){c.dispose();}
}
class FieldSpec {final String key,label;final bool numeric;final String? initial;const FieldSpec(this.key,this.label,{this.numeric=false,this.initial});}

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, a, _) {
        final projectFields = <FieldSpec>[
          const FieldSpec('name', 'Nom'),
          const FieldSpec('location', 'Localisation'),
          const FieldSpec('client', 'Client'),
          const FieldSpec('budget', 'Budget DT', numeric: true),
          const FieldSpec('deadline', 'Échéance', initial: '2027-01-01'),
          const FieldSpec('progress', 'Avancement %', numeric: true, initial: '0'),
          const FieldSpec('penaltyPerDay', 'Pénalité / jour DT', numeric: true, initial: '0'),
          const FieldSpec('materialsCost', 'Coût matériaux', numeric: true, initial: '0'),
          const FieldSpec('workersCost', 'Coût ouvriers', numeric: true, initial: '0'),
          const FieldSpec('subcontractorsCost', 'Sous-traitants', numeric: true, initial: '0'),
          const FieldSpec('otherExpenses', 'Autres dépenses', numeric: true, initial: '0'),
        ];
        final children = <Widget>[
          ...a.projects.map((project) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text('${project['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                      badge(deadlineLabel(project['deadline'] as String?), deadlineColor(project['deadline'] as String?)),
                    ]),
                    Text('Client : ${project['client']}', style: const TextStyle(color: Color(0xFF7890B0), fontSize: 11)),
                    Text('📍 ${project['location']}', style: const TextStyle(color: Color(0xFF7890B0), fontSize: 11)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: Text('Marché : ${dt(project['budget'] as num)} DT', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                      Text('Délai : ${project['deadline']}', style: const TextStyle(fontSize: 11)),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text('Avancement : ${project['progress']}%'),
                      const Spacer(),
                      Text('Pénalité/j : ${dt(project['penaltyPerDay'] as num)} DT', style: const TextStyle(color: amber, fontSize: 11)),
                    ]),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: ((project['progress'] as num) / 100).clamp(0, 1).toDouble(),
                        minHeight: 6, color: orange, backgroundColor: bg,
                      ),
                    ),
                    Row(children: [
                      TextButton(
                        onPressed: () => editDialog(context, 'Modifier chantier', projectFields, project,
                          (values) => a.save('projects', values, id: project['id'] as String)),
                        child: const Text('Modifier'),
                      ),
                      TextButton(
                        onPressed: () => confirmDelete(context, () => a.remove('projects', project['id'] as String)),
                        child: const Text('Supprimer', style: TextStyle(color: red)),
                      ),
                    ]),
                  ],
                ),
              ),
            );
          }),
          section('Délais & pénalités'),
          ...a.projects.map((project) {
            final days = DateTime.parse(project['deadline'] as String).difference(DateTime.now()).inDays;
            final penalty = days < 0 ? days.abs() * (project['penaltyPerDay'] as num) : 0;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${project['name']}', style: const TextStyle(fontSize: 12)),
              subtitle: Text('Échéance ${project['deadline']} • ${dt(penalty)} DT de pénalité estimée',
                style: const TextStyle(fontSize: 10, color: Color(0xFF7890B0))),
              trailing: badge(deadlineLabel(project['deadline'] as String?), deadlineColor(project['deadline'] as String?)),
            );
          }),
          section('Rentabilité financière'),
          ...a.projects.map((project) {
            final expenses = (project['materialsCost'] as num) +
              (project['workersCost'] as num) +
              (project['subcontractorsCost'] as num) +
              (project['otherExpenses'] as num);
            final budget = project['budget'] as num;
            final profit = budget - expenses;
            final margin = budget == 0 ? 0.0 : profit / budget * 100;
            return Card(
              child: ListTile(
                title: Text('${project['name']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                subtitle: Text('Dépenses : ${dt(expenses)} DT • Marge : ${margin.toStringAsFixed(1)}%',
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                trailing: Text('${dt(profit)} DT', style: TextStyle(color: profit >= 0 ? green : red, fontWeight: FontWeight.w800)),
              ),
            );
          }),
          section('Sous-traitants', trailing: addButton('Ajouter', () {
            if (a.projects.isEmpty) return;
            editDialog(context, 'Nouveau sous-traitant', [
              const FieldSpec('name', 'Entreprise'),
              const FieldSpec('lot', 'Lot'),
              const FieldSpec('payMode', 'Mode de paiement', initial: 'forfait'),
              const FieldSpec('totalQty', 'Quantité totale', numeric: true, initial: '1'),
              const FieldSpec('completedQty', 'Quantité réalisée', numeric: true, initial: '0'),
              const FieldSpec('unitRate', 'Tarif unitaire', numeric: true, initial: '0'),
              const FieldSpec('delayDaysTotal', 'Délai total jours', numeric: true, initial: '30'),
              const FieldSpec('delayDaysLeft', 'Jours restants', numeric: true, initial: '30'),
            ], null, (values) => a.save('subcontractors', {
              'id': 'sub${DateTime.now().millisecondsSinceEpoch}',
              'siteId': a.projects.first['id'],
              'status': 'active',
              ...values,
            }));
          })),
          ...a.subs.map((sub) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text('${sub['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
                    badge('${sub['delayDaysLeft']} j restants', amber),
                  ]),
                  Text('${sub['lot']} • ${projectName(a, sub['siteId'])}', style: const TextStyle(color: Color(0xFF7890B0), fontSize: 10)),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: ((sub['completedQty'] as num) / (sub['totalQty'] as num)).clamp(0, 1).toDouble(),
                    color: orange, backgroundColor: bg,
                  ),
                  Text('${dt(sub['completedQty'] as num)} / ${dt(sub['totalQty'] as num)} • ${dt((sub['completedQty'] as num) * (sub['unitRate'] as num))} DT',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                  Row(children: [
                    TextButton(
                      onPressed: () => editDialog(context, 'Modifier sous-traitant', [
                        const FieldSpec('name', 'Entreprise'), const FieldSpec('lot', 'Lot'),
                        const FieldSpec('totalQty', 'Quantité totale', numeric: true),
                        const FieldSpec('completedQty', 'Quantité réalisée', numeric: true),
                        const FieldSpec('unitRate', 'Tarif unitaire', numeric: true),
                        const FieldSpec('delayDaysTotal', 'Délai total jours', numeric: true),
                        const FieldSpec('delayDaysLeft', 'Jours restants', numeric: true),
                      ], sub, (values) => a.save('subcontractors', values, id: sub['id'] as String)),
                      child: const Text('Modifier'),
                    ),
                    TextButton(
                      onPressed: () => confirmDelete(context, () => a.remove('subcontractors', sub['id'] as String)),
                      child: const Text('Supprimer', style: TextStyle(color: red)),
                    ),
                  ]),
                ],
              ),
            ),
          )),
        ];
        return Page(
          title: 'Chantiers (${a.projects.length})',
          action: addButton('Nouveau', () => editDialog(context, 'Nouveau chantier', projectFields, null, (values) async {
            await a.save('projects', {
              'id': 'c${DateTime.now().millisecondsSinceEpoch}',
              ...values,
              'startDate': DateTime.now().toIso8601String().substring(0, 10),
              'assignedWorkers': '',
            });
          })),
          child: Column(children: children),
        );
      },
    );
  }
}

Future<void> confirmDelete(BuildContext context,VoidCallback action) async {final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:card,title:const Text('Confirmer la suppression'),content:const Text('Cette action est irréversible.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annuler')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Supprimer'))]));if(ok==true)action();}

class StocksScreen extends StatelessWidget {
  const StocksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, a, _) {
        return Page(
          title: 'Stocks Matériaux',
          action: addButton('Stock', () {
            if (a.projects.isEmpty) return;
            editDialog(context, 'Ajouter matériau', [
              const FieldSpec('material', 'Matériau'),
              const FieldSpec('unit', 'Unité', initial: 'Sacs'),
              const FieldSpec('initialQty', 'Quantité initiale', numeric: true, initial: '0'),
              const FieldSpec('consumedQty', 'Quantité consommée', numeric: true, initial: '0'),
              const FieldSpec('minThreshold', 'Seuil minimum', numeric: true, initial: '0'),
              const FieldSpec('unitPrice', 'Prix unitaire DT', numeric: true, initial: '0'),
            ], null, (values) => a.save('stocks', {
              'id': 's${DateTime.now().millisecondsSinceEpoch}',
              'siteId': a.projects.first['id'],
              ...values,
            }));
          }),
          child: Column(children: a.stocks.map((stock) {
            final quantity = (stock['initialQty'] as num) - (stock['consumedQty'] as num);
            final low = quantity < (stock['minThreshold'] as num);
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text('${stock['material']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                      badge('${dt(quantity)} ${stock['unit']}', low ? red : green),
                    ]),
                    const SizedBox(height: 5),
                    Text('Seuil min : ${dt(stock['minThreshold'] as num)} • ${projectName(a, stock['siteId'])}',
                      style: const TextStyle(color: Color(0xFF7890B0), fontSize: 11)),
                    Row(children: [
                      TextButton(onPressed: () => stockMovement(context, a, stock, true), child: const Text('+ Réappro')),
                      TextButton(onPressed: () => stockMovement(context, a, stock, false), child: const Text('Consommer')),
                      TextButton(onPressed: () => showStockHistory(context, a, stock), child: const Text('Historique')),
                      const Spacer(),
                      IconButton(
                        onPressed: () => editDialog(context, 'Modifier stock', [
                          const FieldSpec('material', 'Matériau'), const FieldSpec('unit', 'Unité'),
                          const FieldSpec('initialQty', 'Quantité initiale', numeric: true),
                          const FieldSpec('consumedQty', 'Consommée', numeric: true),
                          const FieldSpec('minThreshold', 'Seuil', numeric: true),
                          const FieldSpec('unitPrice', 'Prix unitaire', numeric: true),
                        ], stock, (values) => a.save('stocks', values, id: stock['id'] as String)),
                        icon: const Icon(Icons.edit, size: 18),
                      ),
                      IconButton(
                        onPressed: () => confirmDelete(context, () => a.remove('stocks', stock['id'] as String)),
                        icon: const Icon(Icons.delete_outline, color: red, size: 18),
                      ),
                    ]),
                  ],
                ),
              ),
            );
          }).toList()),
        );
      },
    );
  }
}
Future<void> stockMovement(BuildContext context,AppProvider a,Map<String,Object?> s,bool incoming) async {
 final qty=TextEditingController(),note=TextEditingController();
 await showDialog(context:context,builder:(c)=>AlertDialog(backgroundColor:card,title:Text(incoming?'Réapprovisionnement':'Consommation'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantité')),TextField(controller:note,decoration:const InputDecoration(labelText:'Note / motif'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Annuler')),FilledButton(onPressed:()async{final n=double.tryParse(qty.text)??0;if(n>0){await a.stockMove(s,n,incoming,note.text);if(c.mounted)Navigator.pop(c);}},child:const Text('Valider'))]));
 qty.dispose();note.dispose();
}

class WorkersScreen extends StatelessWidget {
  const WorkersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, a, _) {
        return Page(
          title: 'Ouvriers & Journal (${a.workers.length})',
          action: addButton('Ouvrier', () {
            if (a.projects.isEmpty) return;
            editDialog(context, 'Ajouter ouvrier', [
              const FieldSpec('name', 'Nom'), const FieldSpec('role', 'Spécialité'),
              const FieldSpec('rate', 'Tarif / salaire DT', numeric: true),
              const FieldSpec('todayTask', 'Tâche du jour'),
              const FieldSpec('payType', 'Type paiement', initial: 'journalier'),
            ], null, (values) => a.save('workers', {
              'id': 'w${DateTime.now().millisecondsSinceEpoch}',
              'siteId': a.projects.first['id'], 'statusToday': 'present',
              'daysWorkedThisMonth': 0, ...values,
            }));
          }),
          child: Column(children: [
            ...a.workers.map((worker) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text('${worker['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                      badge(worker['statusToday'] == 'present' ? 'P' : worker['statusToday'] == 'half' ? '1/2' : 'A',
                        worker['statusToday'] == 'present' ? green : worker['statusToday'] == 'half' ? amber : red),
                    ]),
                    Text('${worker['role']} • ${projectName(a, worker['siteId'])}', style: const TextStyle(color: Color(0xFF7890B0), fontSize: 11)),
                    const SizedBox(height: 6),
                    Text('📝 ${worker['todayTask']}', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                    const SizedBox(height: 5),
                    Row(children: [
                      Text('Tarif : ${dt(worker['rate'] as num)} DT', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                      const Spacer(),
                      ...['present', 'half', 'absent'].map((status) {
                        final label = status == 'present' ? 'P' : status == 'half' ? '1/2' : 'A';
                        final statusColor = status == 'present' ? green : status == 'half' ? amber : red;
                        return Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: OutlinedButton(
                            onPressed: () => markWorker(context, a, worker, status),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: worker['statusToday'] == status ? statusColor.withValues(alpha: .25) : surface,
                              minimumSize: const Size(40, 30),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: Text(label, style: const TextStyle(fontSize: 11)),
                          ),
                        );
                      }),
                    ]),
                    Row(children: [
                      TextButton(onPressed: () => showJournal(context, a, worker), child: const Text('Journal')),
                      TextButton(
                        onPressed: () => editDialog(context, 'Modifier ouvrier', [
                          const FieldSpec('name', 'Nom'), const FieldSpec('role', 'Spécialité'),
                          const FieldSpec('rate', 'Tarif', numeric: true), const FieldSpec('todayTask', 'Tâche du jour'),
                          const FieldSpec('payType', 'Type paiement'),
                        ], worker, (values) => a.save('workers', values, id: worker['id'] as String)),
                        child: const Text('Modifier'),
                      ),
                      TextButton(
                        onPressed: () => confirmDelete(context, () => a.remove('workers', worker['id'] as String)),
                        child: const Text('Supprimer', style: TextStyle(color: red)),
                      ),
                    ]),
                  ],
                ),
              ),
            )),
            section('Journal quotidien'),
            Text('${a.journal.length} pointages enregistrés', style: const TextStyle(color: Color(0xFF7890B0), fontSize: 12)),
          ]),
        );
      },
    );
  }
}

Future<void> markWorker(BuildContext context,AppProvider a,Map<String,Object?> w,String status) async {
 final task=TextEditingController(text:w['todayTask']?.toString()??'');
 await showDialog(context:context,builder:(c)=>AlertDialog(backgroundColor:card,title:Text('Pointage • ${w['name']}'),content:TextField(controller:task,maxLines:3,decoration:const InputDecoration(labelText:'Tâche / commentaire')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Annuler')),FilledButton(onPressed:()async{await a.attendance(w,status,task.text);if(c.mounted)Navigator.pop(c);},child:const Text('Enregistrer'))]));
 task.dispose();
}
Future<void> showJournal(BuildContext context, AppProvider a, Map<String, Object?> worker) async {
  final rows = a.journal.where((entry) => entry['workerId'] == worker['id']).toList();
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: card,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Journal • ${worker['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              empty('Aucun historique')
            else
              ...rows.map((entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${entry['date']} • ${entry['status']}', style: const TextStyle(fontSize: 12)),
                subtitle: Text('${entry['task']}', style: const TextStyle(fontSize: 11)),
                trailing: Text('${dt(entry['dayPay'] as num)} DT'),
              )),
          ],
        ),
      ),
    ),
  );
}

class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, a, _) {
        final invoiceCards = a.invoices.map<Widget>((invoice) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text('${invoice['id']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    badge(invoice['status'] == 'paid' ? 'Payée' : 'En Attente', invoice['status'] == 'paid' ? green : red),
                  ]),
                  Text('${invoice['thirdParty']}', style: const TextStyle(color: Color(0xFF7890B0), fontSize: 11)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: Text('${dt(invoice['amount'] as num)} DT', style: const TextStyle(color: green, fontWeight: FontWeight.w800, fontSize: 15))),
                    Text('${invoice['dueDate']}', style: const TextStyle(fontSize: 11, color: Color(0xFF7890B0))),
                  ]),
                  Row(children: [
                    TextButton(onPressed: () => editInvoice(context, a, invoice), child: const Text('Modifier')),
                    TextButton(
                      onPressed: () => confirmDelete(context, () => a.remove('invoices', invoice['id'] as String)),
                      child: const Text('Supprimer', style: TextStyle(color: red)),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => a.save('invoices', {'status': invoice['status'] == 'paid' ? 'pending' : 'paid'}, id: invoice['id'] as String),
                      child: Text(invoice['status'] == 'paid' ? 'Marquer attente' : 'Marquer payée'),
                    ),
                  ]),
                ],
              ),
            ),
          );
        }).toList();

        return Page(
          title: 'Factures (${a.invoices.length})',
          action: Wrap(
            spacing: 4,
            children: [
              addButton('Scanner', () => ocrDialog(context, a)),
              IconButton(onPressed: () => editInvoice(context, a, null), icon: const Icon(Icons.add_circle_outline, color: orange)),
            ],
          ),
          child: Column(children: [
            ...invoiceCards,
            section('Synthèse financière'),
            kpi(
              'Total facturé',
              '${dt(a.invoices.fold<num>(0, (sum, invoice) => sum + (invoice['amount'] as num)))} DT',
              'Client + fournisseur',
              green,
            ),
          ]),
        );
      },
    );
  }
}

Future<void> editInvoice(BuildContext context, AppProvider a, Map<String, Object?>? invoice) async {
  final fields = <FieldSpec>[
    const FieldSpec('id', 'Numéro facture'),
    const FieldSpec('type', 'Type (client/fournisseur)', initial: 'client'),
    const FieldSpec('thirdParty', 'Client / Fournisseur'),
    const FieldSpec('dueDate', 'Date échéance', initial: '2027-01-01'),
    const FieldSpec('amount', 'Montant DT', numeric: true),
    const FieldSpec('status', 'Statut paid/pending', initial: 'pending'),
  ];
  await editDialog(
    context,
    invoice == null ? 'Nouvelle facture' : 'Modifier facture',
    fields,
    invoice,
    (values) async {
      final projectId = invoice?['siteId'] ?? (a.projects.isNotEmpty ? a.projects.first['id'] : '');
      final invoiceId = invoice?['id'] ?? 'FAC-${DateTime.now().millisecondsSinceEpoch}';
      await a.save('invoices', {'siteId': projectId, 'id': invoiceId, ...values}, id: invoice == null ? null : invoice['id'] as String);
    },
  );
}

Future<void> ocrDialog(BuildContext context, AppProvider a) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: card,
      title: const Text('Scanner une facture (OCR)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.document_scanner_outlined, size: 52, color: orange),
          SizedBox(height: 10),
          Text('Simulation OCR : les informations détectées sont préremplies pour démonstration.'),
          SizedBox(height: 12),
          Text('FAC-DEMO-001 • Fournisseur : Ciments de Bizerte • 7 400 DT',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Fermer')),
        FilledButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            editDialog(context, 'Valider données OCR', [
              const FieldSpec('id', 'Numéro', initial: 'FAC-DEMO-001'),
              const FieldSpec('type', 'Type', initial: 'fournisseur'),
              const FieldSpec('thirdParty', 'Fournisseur', initial: 'Ciments de Bizerte'),
              const FieldSpec('dueDate', 'Échéance', initial: '2026-12-15'),
              const FieldSpec('amount', 'Montant DT', numeric: true, initial: '7400'),
              const FieldSpec('status', 'Statut', initial: 'pending'),
            ], null, (values) async {
              final projectId = a.projects.isNotEmpty ? a.projects.first['id'] : '';
              await a.save('invoices', {'siteId': projectId, ...values});
            });
          },
          child: const Text('Utiliser les données'),
        ),
      ],
    ),
  );
}

Future<void> showStockHistory(BuildContext context, AppProvider a, Map<String, Object?> stock) async {
  final rows = await a.db!.query(
    'stock_movements',
    where: 'stockId = ?',
    whereArgs: [stock['id']],
    orderBy: 'id DESC',
  );
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: card,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mouvements • ${stock['material']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              empty('Aucun mouvement enregistré')
            else
              ...rows.map((movement) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${movement['kind']} • ${dt(movement['quantity'] as num)} ${stock['unit']}',
                  style: const TextStyle(fontSize: 12)),
                subtitle: Text('${movement['createdAt']} • ${movement['note']}',
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
              )),
          ],
        ),
      ),
    ),
  );
}
