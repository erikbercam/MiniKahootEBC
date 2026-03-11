import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../services/firebase_service.dart';

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});
  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  String? gameId;
  int? gameCode;
  bool gameStarted = false;
  Timer? _timer;
  int _timeLeft = 10;

  void _startTimer(int current, int total) {
    _timer?.cancel();
    _timeLeft = 10;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_timeLeft == 0) {
        timer.cancel();

        Future.delayed(const Duration(seconds: 3), () => _nextQuestion(current, total));
      } else {
        if (mounted) setState(() => _timeLeft--);
        if (gameId != null) {
          await FirebaseFirestore.instance.collection('games').doc(gameId!).update({'timer': _timeLeft});
        }
      }
    });
  }

  void _startKahoot() async {
    if (gameId != null) {
      var questions = [
        {'question': '¿Cuál es la capital de España?', 'options': ['Barcelona', 'Madrid', 'Sevilla', 'Valencia'], 'correctIndex': 1},
        {'question': '¿Qué lenguaje usa Flutter?', 'options': ['Java', 'Python', 'Dart', 'Kotlin'], 'correctIndex': 2},
        {'question': '¿Quién fundó Microsoft?', 'options': ['Elon Musk', 'Steve Jobs', 'Bill Gates', 'Mark Zuckerberg'], 'correctIndex': 2},
        {'question': '¿Planeta más grande?', 'options': ['Marte', 'Júpiter', 'Saturno', 'Tierra'], 'correctIndex': 1},
        {'question': '¿Año llegada a la Luna?', 'options': ['1965', '1969', '1972', '1959'], 'correctIndex': 1},
        {'question': '¿Elemento químico "Au"?', 'options': ['Plata', 'Cobre', 'Oro', 'Hierro'], 'correctIndex': 2},
        {'question': '¿Huesos adulto?', 'options': ['180', '206', '250', '300'], 'correctIndex': 1},
        {'question': '¿Océano más grande?', 'options': ['Atlántico', 'Índico', 'Ártico', 'Pacífico'], 'correctIndex': 3},
        {'question': '¿Autor Don Quijote?', 'options': ['Lope de Vega', 'Cervantes', 'Quevedo', 'Góngora'], 'correctIndex': 1},
        {'question': '¿Capital de Francia?', 'options': ['Lyon', 'Marsella', 'París', 'Niza'], 'correctIndex': 2},
        {'question': '¿Continentes?', 'options': ['4', '5', '6', '7'], 'correctIndex': 2},
        {'question': '¿Color esmeralda?', 'options': ['Azul', 'Rojo', 'Verde', 'Amarillo'], 'correctIndex': 2},
        {'question': '¿Ballena es...?', 'options': ['Pez', 'Mamífero', 'Anfibio', 'Reptil'], 'correctIndex': 1},
        {'question': '¿Símbolo Agua?', 'options': ['CO2', 'O2', 'H2O', 'NaCl'], 'correctIndex': 2},
        {'question': '¿Minutos en una hora?', 'options': ['50', '60', '80', '100'], 'correctIndex': 1},
      ];
      await FirebaseFirestore.instance.collection('games').doc(gameId!).update({
        'status': 'playing',
        'currentQuestionIndex': 0,
        'questions': questions,
        'timer': 10
      });
      setState(() => gameStarted = true);
      _startTimer(0, questions.length);
    }
  }

  void _nextQuestion(int currentIndex, int totalQuestions) async {
    if (gameId == null || !mounted) return;
    if (currentIndex + 1 < totalQuestions) {
      await FirebaseFirestore.instance.collection('games').doc(gameId!).update({
        'currentQuestionIndex': currentIndex + 1,
        'timer': 10
      });
      _startTimer(currentIndex + 1, totalQuestions);
    } else {
      _timer?.cancel();
      await FirebaseFirestore.instance.collection('games').doc(gameId!).update({'status': 'finished'});
    }
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Panel del Profesor"), backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
      body: SingleChildScrollView(child: Center(child: Column(children: [
        const SizedBox(height: 20),
        if (gameId == null) ...[
          const Icon(Icons.school, size: 80, color: Colors.deepPurple),
          ElevatedButton(onPressed: () async {
            var gameData = await FirebaseService.createGame();
            setState(() { gameId = gameData['id']; gameCode = gameData['code']; });
          }, child: const Text('Crear Nuevo Kahoot')),
        ],
        if (gameId != null && !gameStarted) ...[
          Text('Código: $gameCode', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
          ElevatedButton(onPressed: _startKahoot, child: const Text('¡EMPEZAR!')),
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('games').doc(gameId!).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || !snapshot.data!.exists) return const SizedBox();
              var data = snapshot.data!.data() as Map<String, dynamic>;
              if (!data.containsKey('players')) return const Text("Esperando alumnos...");
              List players = data['players'] ?? [];
              return ListView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: players.length, itemBuilder: (context, index) => ListTile(leading: const Icon(Icons.person), title: Text(players[index])));
            },
          ),
        ],
        if (gameStarted && gameId != null) ...[
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('games').doc(gameId!).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || !snapshot.data!.exists) return const CircularProgressIndicator();
              var data = snapshot.data!.data() as Map<String, dynamic>;

              if (data['status'] == 'finished') {
                List playersData = List.from(data['players_data'] ?? []);
                playersData.sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
                return Column(children: [
                  const Text(" PODIO FINAL ", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  ...playersData.take(5).map((p) => ListTile(title: Text(p['name']), trailing: Text("${p['score']} pts"))),
                  ElevatedButton(onPressed: () async {
                    await FirebaseFirestore.instance.collection('games').doc(gameId!).delete();
                    setState(() { gameId = null; gameStarted = false; });
                  }, child: const Text("Cerrar Partida"))
                ]);
              }

              int current = data['currentQuestionIndex'] ?? 0;
              var questions = data['questions'] as List;
              var q = questions[current];
              int displayTime = data['timer'] ?? 0;

              return Column(children: [
                Text("$displayTime", style: TextStyle(fontSize: 60, fontWeight: FontWeight.bold, color: displayTime < 4 ? Colors.red : Colors.deepPurple)),
                Padding(padding: const EdgeInsets.all(20), child: Text(q['question'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                const Text("Esperando a que termine el tiempo...", style: TextStyle(fontStyle: FontStyle.italic))
              ]);
            },
          ),
        ]
      ]))),
    );
  }
}