import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyBLr9RBJXTYLwWhzg3_tGWC_UxpMhIsFzM",
      authDomain: "fruitcatcher-d44e4.firebaseapp.com",
      projectId: "fruitcatcher-d44e4",
      storageBucket: "fruitcatcher-d44e4.firebasestorage.app",
      messagingSenderId: "971800516160",
      appId: "1:971800516160:web:734ab1b53f8ff0f1ea71a5",
      measurementId: "G-8GZ2XD80ZS",
    ),
  );
  runApp(const FruitCatcherApp());
}

class FruitCatcherApp extends StatelessWidget {
  const FruitCatcherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fruit Catcher',
      theme: ThemeData(primarySwatch: Colors.orange),
      home: const HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _scale = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void startGame() {
    _controller.stop();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const GamePage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color.fromARGB(255, 200, 150, 74),
              const Color.fromARGB(255, 219, 126, 159),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(scale: _scale, child: const CuteTitle()),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: startGame,
              icon: const Icon(Icons.play_arrow),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 6.0),
                child: Text('Start Game', style: TextStyle(fontSize: 18)),
              ),
              style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
            ),
            const SizedBox(height: 12),
            const Text(
              'Drag the basket left-right to catch falling fruits!',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class CuteTitle extends StatelessWidget {
  const CuteTitle({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset('assets/images/joystick.png', height: 120, width: 120),
        SizedBox(height: 8),
        Text(
          'GamifyX',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
            fontFamily: 'Cursive',
          ),
        ),
      ],
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});
  @override
  State<GamePage> createState() => _GamePageState();
}

class Fruit {
  Offset position;
  final String kind; // for display
  final double size;
  final String? imagePath;
  Fruit({
    required this.position,
    required this.kind,
    required this.size,
    this.imagePath,
  });
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  final Random _rand = Random();
  late Timer _spawnTimer;
  List<Fruit> fruits = [];
  double basketX = 0.5; // normalized 0..1 (center)
  int score = 0;
  int lives = 5;
  bool isPaused = false;
  bool isGameOver = false;
  double fruitFallSpeed = 130; // pixels per second
  late Ticker _ticker;
  Duration lastTick = Duration.zero;
  final List<Map<String, dynamic>> fruitPool = [
    {'kind': 'Apple', 'image': 'assets/images/apple.png'},
    {'kind': 'Blueberry', 'image': 'assets/images/blueberry.png'},
    {'kind': 'Mango', 'image': 'assets/images/mango.png'},
    {'kind': 'Orange', 'image': 'assets/images/orange.png'},
    {'kind': 'Pear', 'image': 'assets/images/pear.png'},
    {'kind': 'Pineapple', 'image': 'assets/images/pineapple.png'},
    {'kind': 'Strawberry', 'image': 'assets/images/strawberry.png'},
  ];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _spawnTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _spawnFruit(),
    );
  }

  @override
  void dispose() {
    _spawnTimer.cancel();
    _ticker.dispose();
    super.dispose();
  }

  void _spawnFruit() {
    if (isGameOver || isPaused) return;
    final kindIdx = _rand.nextInt(fruitPool.length);
    final kind = fruitPool[kindIdx]['kind'] as String;
    final imagePath = fruitPool[kindIdx]['image'] as String;
    final size = 18.0 + _rand.nextDouble() * 12;
    final xNorm = 0.08 + _rand.nextDouble() * 0.84;
    fruits.add(
      Fruit(
        position: Offset(xNorm, 0.02),
        imagePath: imagePath,
        kind: kind,
        size: size,
      ),
    );
    // limit to avoid memory growth
    if (fruits.length > 30) fruits.removeRange(0, 5);
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - lastTick).inMilliseconds / 1000.0;
    lastTick = elapsed;
    if (dt <= 0) return;
    if (isPaused || isGameOver) return;
    setState(() {
      final screenW = MediaQuery.of(context).size.width;
      final screenH = MediaQuery.of(context).size.height;
      final basketWidth = screenW * 0.28;
      for (int i = fruits.length - 1; i >= 0; i--) {
        Fruit f = fruits[i];
        final dy = fruitFallSpeed * dt / screenH; // normalized
        f.position = Offset(f.position.dx, f.position.dy + dy);
        // check collision with basket rectangle
        final fx = f.position.dx * screenW;
        final fy = f.position.dy * screenH;
        final basketCenterX = basketX * screenW;
        final basketTopY = screenH - 160;
        final basketLeft = basketCenterX - basketWidth / 2;
        final basketRight = basketCenterX + basketWidth / 2;
        final fruitRadius = f.size;
        if (fy + fruitRadius >= basketTopY &&
            fy - fruitRadius <= basketTopY + 60) {
          if (fx >= basketLeft && fx <= basketRight) {
            // caught
            score += 10;
            fruits.removeAt(i);
            // small burst effect could be added (simple temporary score +)
            continue;
          }
        }
        // if missed beyond screen
        if (f.position.dy * screenH > screenH + 50) {
          fruits.removeAt(i);
          lives -= 1;
          if (lives <= 0) {
            isGameOver = true;
            _showGameOver();
            break;
          }
        }
      }
    });
  }

  void _restart() {
    setState(() {
      fruits.clear();
      score = 0;
      lives = 5;
      isGameOver = false;
      isPaused = false;
    });
  }

  void _handleDrag(DragUpdateDetails details) {
    final screenW = MediaQuery.of(context).size.width;
    setState(() {
      basketX += details.delta.dx / screenW;
      basketX = basketX.clamp(0.05, 0.95);
    });
  }

  void _showGameOver() async {
    int worldRecord = 0;

    try {
      // 1. Database se current High Score mangwao
      final docRef = FirebaseFirestore.instance
          .collection('game_data')
          .doc('high_score_doc');
      DocumentSnapshot snapshot = await docRef.get();

      if (snapshot.exists) {
        worldRecord = (snapshot.data() as Map<String, dynamic>)['score'] ?? 0;
      }

      // 2. Agar current score record se bada hai, to update kardo
      if (score > worldRecord) {
        await docRef.update({'score': score});
        worldRecord = score; // Display ke liye naya record set karein
      }
    } catch (e) {
      print("Error fetching/updating score: $e");
    }

    // 3. Game Over Dialog dikhayein
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          backgroundColor: Colors.blueGrey[900],
          title: const Text(
            'Game Over',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your Score: $score',
                style: const TextStyle(color: Colors.white, fontSize: 20),
              ),
              const SizedBox(height: 10),
              // Yahan World High Score nazar aayega
              Text(
                '🏆 World Record: $worldRecord',
                style: const TextStyle(
                  color: Colors.yellowAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text('Try again?', style: TextStyle(color: Colors.white70)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _restart(); // Aapka purana restart function
              },
              child: const Text(
                'Retry',
                style: TextStyle(color: Colors.greenAccent),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const HomePage()),
                );
              },
              child: const Text(
                'Exit',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;
    final basketWidth = screenW * 0.28;
    final basketHeight = 80.0;
    return Scaffold(
      backgroundColor: Colors.orange.shade50,
      body: SafeArea(
        child: Stack(
          children: [
            // score & lives
            Positioned(
              top: 12,
              left: 14,
              child: Text(
                'Score: $score',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 14,
              child: Row(
                children: [
                  const Text('Lives: ', style: TextStyle(fontSize: 16)),
                  for (int i = 0; i < lives; i++)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.0),
                      child: Icon(Icons.favorite, color: Colors.red, size: 20),
                    ),
                  for (int i = 0; i < 5 - lives; i++)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.0),
                      child: Icon(
                        Icons.favorite_border,
                        color: Colors.grey,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
            // fruits
            ...fruits.map((f) {
              final left = f.position.dx * screenW - f.size;
              final top = f.position.dy * screenH - f.size;
              return Positioned(
                left: left,
                top: top,
                child: FruitWidget(
                  size: f.size,
                  imagePath: f.imagePath,
                  label: f.kind[0],
                ),
              );
            }),
            // basket
            Positioned(
              left: basketX * screenW - basketWidth / 2,
              top: screenH - 160,
              child: GestureDetector(
                onHorizontalDragUpdate: _handleDrag,
                child: SizedBox(
                  width: basketWidth,
                  height: basketHeight,
                  child: CustomPaint(painter: BasketPainter()),
                ),
              ),
            ),
            // bottom ground with cute text
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Score: $score: \nTryagain?',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isPaused = !isPaused;
                          });
                        },
                        child: Text(isPaused ? 'Resume' : 'Pause'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: _restart,
                        child: const Text('Restart'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const HomePage()),
                          );
                        },
                        child: const Text('Home'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FruitWidget extends StatelessWidget {
  final double size;
  final String? imagePath;
  final String label;
  const FruitWidget({
    super.key,
    required this.size,
    required this.imagePath,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 2,
      height: size * 2,
      child: Column(
        children: [
          CustomPaint(
            size: Size(size * 2, size * 2),
            child: Image.asset(imagePath!, fit: BoxFit.contain),
          ),
        ],
      ),
    );
  }
}

class FruitPainter extends CustomPainter {
  final Color color;
  final String label;
  FruitPainter({required this.color, required this.label});
  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2 - 2;
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = color;
    canvas.drawCircle(center, r, paint);
    // small shine
    final shine = Paint()..color = Colors.white.withAlpha(6);
    canvas.drawCircle(center - Offset(r * 0.4, r * 0.4), r * 0.22, shine);
    // label letter
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: r * 0.9,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BasketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.brown.shade700;
    final rect = Rect.fromLTWH(
      0,
      size.height * 0.2,
      size.width,
      size.height * 0.6,
    );
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
    );
    canvas.drawRRect(rrect, paint);
    // rim
    final rimPaint = Paint()..color = Colors.brown.shade900;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.12, size.width, size.height * 0.12),
      rimPaint,
    );
    // weave lines
    final line = Paint()
      ..color = Colors.brown.shade500
      ..strokeWidth = 2;
    for (double i = 8; i < size.width; i += 12) {
      canvas.drawLine(
        Offset(i, size.height * 0.25),
        Offset(i - 8, size.height * 0.8),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
