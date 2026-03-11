import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});
  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  String? gameDocId;
  String? playerName;
  bool joined = false;
  int lastAnsweredIndex = -1;
  bool? isCurrentAnswerCorrect;

  void _joinGame() async {
    String inputCode = _codeController.text.trim();
    if (inputCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Introduce el PIN"), backgroundColor: Colors.orange));
      return;
    }
    try {
      var query = await FirebaseFirestore.instance.collection('games').where('code', isEqualTo: int.parse(inputCode)).get();
      if (query.docs.isNotEmpty) {
        setState(() => gameDocId = query.docs.first.id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("PIN no encontrado"), backgroundColor: Colors.red));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error: Solo números"), backgroundColor: Colors.red));
    }
  }

  void _confirmName() async {
    String name = _nameController.text.trim();
    if (name.isEmpty) return;
    await FirebaseFirestore.instance.collection('games').doc(gameDocId!).update({
      'players': FieldValue.arrayUnion([name]),
      'players_data': FieldValue.arrayUnion([{'name': name, 'score': 0}])
    });
    setState(() { playerName = name; joined = true; });
  }

  @override
  Widget build(BuildContext context) {
    if (gameDocId == null) {
      return Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(30.0), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text("PIN del Juego", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        TextField(controller: _codeController, textAlign: TextAlign.center, keyboardType: TextInputType.number),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _joinGame, child: const Text("SIGUIENTE"))
      ]))));
    }

    if (!joined) {
      return Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(30.0), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text("Nickname", style: TextStyle(fontSize: 22)),
        TextField(controller: _nameController, textAlign: TextAlign.center, maxLength: 12),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _confirmName, child: const Text("¡LISTO!"))
      ]))));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('games').doc(gameDocId!).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        var data = snapshot.data!.data() as Map<String, dynamic>;
        String status = data['status'] ?? 'waiting';
        int currentIndex = data['currentQuestionIndex'] ?? 0;
        int seconds = data['timer'] ?? 0;


        if (seconds == 0 && lastAnsweredIndex == currentIndex && status == 'playing') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!Navigator.canPop(context)) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  backgroundColor: isCurrentAnswerCorrect == true ? Colors.green : Colors.red,
                  title: Icon(isCurrentAnswerCorrect == true ? Icons.check_circle : Icons.cancel, color: Colors.white, size: 60),
                  content: Text(isCurrentAnswerCorrect == true ? "¡CORRECTO!" : "¡INCORRECTO!",
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                ),
              );
            }
          });
        }


        if (lastAnsweredIndex != -1 && (lastAnsweredIndex != currentIndex || status == 'finished')) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.canPop(context)) Navigator.of(context).pop();
            setState(() {
              lastAnsweredIndex = (status == 'finished') ? -2 : -1;
              isCurrentAnswerCorrect = null;
            });
          });
        }

        if (status == 'waiting') return Scaffold(backgroundColor: Colors.deepPurple, body: Center(child: Text("¡Hola $playerName!\nEspera al profesor...", textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24))));
        if (status == 'finished') return const Scaffold(backgroundColor: Colors.deepPurple, body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.emoji_events, size: 80, color: Colors.amber), Text("¡Juego Terminado!", style: TextStyle(color: Colors.white, fontSize: 32))])));

        if (!data.containsKey('questions')) return const Scaffold(body: Center(child: CircularProgressIndicator()));

        var questions = data['questions'] as List;
        var question = questions[currentIndex];
        bool yaRespondido = lastAnsweredIndex == currentIndex;

        return Scaffold(
          appBar: AppBar(title: Text("P${currentIndex + 1} | Tiempo: $seconds")),
          body: Column(children: [
            LinearProgressIndicator(value: seconds / 10, color: seconds < 4 ? Colors.red : Colors.green, minHeight: 10),
            Padding(padding: const EdgeInsets.all(20.0), child: Text(question['question'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
            if (yaRespondido && seconds > 0)
              const Expanded(child: Center(child: Text("¡Respuesta enviada!\nEspera a que termine el tiempo...", textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.grey)))),
            if (!yaRespondido)
              Expanded(child: GridView.count(crossAxisCount: 2, children: List.generate(4, (index) {
                List<Color> colors = [Colors.red, Colors.blue, Colors.orange, Colors.green];
                return GestureDetector(
                  onTap: () async {
                    bool esCorrecta = index == question['correctIndex'];
                    setState(() {
                      lastAnsweredIndex = currentIndex;
                      isCurrentAnswerCorrect = esCorrecta;
                    });
                    if (esCorrecta) {
                      var doc = await FirebaseFirestore.instance.collection('games').doc(gameDocId!).get();
                      var pData = List.from(doc['players_data'] ?? []);
                      for (var p in pData) { if (p['name'] == playerName) p['score'] = (p['score'] ?? 0) + 100; }
                      await FirebaseFirestore.instance.collection('games').doc(gameDocId!).update({'players_data': pData});
                    }
                  },
                  child: Card(color: colors[index], child: Center(child: Text(question['options'][index],
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center))),
                );
              }))),
          ]),
        );
      },
    );
  }
}