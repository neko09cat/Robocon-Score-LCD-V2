import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Robocon Score LCD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0175C2)),
        useMaterial3: true,
      ),
      home: const ScoreBoard(),
    );
  }
}

class ScoreBoard extends StatefulWidget {
  const ScoreBoard({super.key});

  @override
  State<ScoreBoard> createState() => _ScoreBoardState();
}

class _ScoreBoardState extends State<ScoreBoard> {
  int redScore = 0;
  int blueScore = 0;
  int timeRemaining = 150; // 2分30秒 = 150秒
  int initialTimeRemaining = 150; // タイマー設定値を保持
  bool isRunning = false;
  bool isCountdown = false;
  int countdownValue = 5;
  Timer? timer;
  final AudioPlayer _audioPlayer = AudioPlayer();

  final TextEditingController _redTeamController = TextEditingController(
    text: 'Red Team',
  );
  final TextEditingController _blueTeamController = TextEditingController(
    text: 'Blue Team',
  );

  void _stopTimer() {
    timer?.cancel();
    setState(() {
      isRunning = false;
      isCountdown = false;
    });
  }

  void _resetTimer() {
    timer?.cancel();
    setState(() {
      timeRemaining = initialTimeRemaining;
      isRunning = false;
      isCountdown = false;
    });
  }

  void _showTimerSettingsDialog() {
    int minutes = timeRemaining ~/ 60;
    int seconds = timeRemaining % 60;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[850],
          title: const Text('タイマー設定', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: '分',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white30),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white),
                  ),
                ),
                keyboardType: TextInputType.number,
                controller: TextEditingController(text: minutes.toString()),
                onChanged: (value) {
                  minutes = int.tryParse(value) ?? 0;
                },
              ),
              TextField(
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: '秒',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white30),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white),
                  ),
                ),
                keyboardType: TextInputType.number,
                controller: TextEditingController(text: seconds.toString()),
                onChanged: (value) {
                  seconds = int.tryParse(value) ?? 0;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: Colors.white70),
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  timeRemaining = minutes * 60 + seconds;
                  initialTimeRemaining = minutes * 60 + seconds;
                });
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _playSound(String filename) async {
    try {
      await _audioPlayer.play(AssetSource(filename));
    } catch (e) {
      debugPrint('Error playing sound: $e');
    }
  }

  void _startCountdown() async {
    if (isCountdown || isRunning) return;

    setState(() {
      isCountdown = true;
      countdownValue = 5;
    });

    // カウントダウン: 5, 4, 3, 2, 1
    for (int i = 5; i > 0; i--) {
      setState(() {
        countdownValue = i;
      });

      // 3秒前から音を鳴らす（音声再生を待たずに次に進む）
      if (i <= 3) {
        _playSound('Count$i.wav');
      }

      await Future.delayed(const Duration(seconds: 1));
    }

    // スタート音を再生
    _playSound('Start.wav');

    // タイマー開始
    setState(() {
      isCountdown = false;
      isRunning = true;
    });

    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (timeRemaining > 0) {
          timeRemaining--;
        }
      });

      // 残り3秒以下でカウントダウン音を鳴らす
      if (timeRemaining <= 3 && timeRemaining > 0) {
        _playSound('Count$timeRemaining.wav');
      } else if (timeRemaining == 0) {
        // タイマーが0になった瞬間にスタート音を鳴らす
        _playSound('Start.wav');
        timer.cancel();
        setState(() {
          isRunning = false;
        });
      }
    });
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Color _getTimerColor() {
    if (timeRemaining == 0) {
      return Colors.red; // タイマー終了時は赤
    } else if (timeRemaining <= 3 && timeRemaining > 0) {
      return Colors.yellow; // 3秒以下は黄色（オレンジ）
    } else {
      return Colors.white; // 通常時は黒
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    _audioPlayer.dispose();
    _redTeamController.dispose();
    _blueTeamController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: SafeArea(
        child: Row(
          children: [
            // 左側：メインスコアボード
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Center(
                      child: isCountdown
                          ? Text(
                              countdownValue.toString(),
                              style: const TextStyle(
                                fontSize: 200,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _formatTime(timeRemaining),
                              style: TextStyle(
                                fontSize: 200,
                                fontWeight: FontWeight.bold,
                                color: _getTimerColor(),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                    ),
                    const Spacer(),
                    // スコアボード
                    Row(
                      children: [
                        // 赤チーム
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                redScore.toString(),
                                style: const TextStyle(
                                  fontSize: 200,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _redTeamController.text,
                                style: const TextStyle(
                                  fontSize: 32,
                                  color: Colors.red,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // 青チーム
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                blueScore.toString(),
                                style: const TextStyle(
                                  fontSize: 200,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _blueTeamController.text,
                                style: const TextStyle(
                                  fontSize: 32,
                                  color: Colors.blue,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
            // 右側：コントロールパネル
            Container(
              width: 300,
              color: Colors.grey[850],
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 赤チーム名入力
                    TextField(
                      controller: _redTeamController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: '赤チーム名',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white30),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white),
                        ),
                      ),
                      onChanged: (value) => setState(() {}),
                    ),
                    const SizedBox(height: 15),
                    // 青チーム名入力
                    TextField(
                      controller: _blueTeamController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: '青チーム名',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white30),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white),
                        ),
                      ),
                      onChanged: (value) => setState(() {}),
                    ),
                    const SizedBox(height: 20),
                    // 赤チームボタン
                    _buildScoreButton('得点追加', Colors.red, () {
                      setState(() => redScore++);
                    }),
                    const SizedBox(height: 10),
                    _buildScoreButton('得点減少', Colors.red, () {
                      setState(() => redScore--);
                    }),
                    const SizedBox(height: 10),
                    _buildScoreButton('得点リセット', Colors.red, () {
                      setState(() => redScore = 0);
                    }),
                    const SizedBox(height: 20),
                    // 青チームボタン
                    _buildScoreButton('得点追加', Colors.blue, () {
                      setState(() => blueScore++);
                    }),
                    const SizedBox(height: 10),
                    _buildScoreButton('得点減少', Colors.blue, () {
                      setState(() => blueScore--);
                    }),
                    const SizedBox(height: 10),
                    _buildScoreButton('得点リセット', Colors.blue, () {
                      setState(() => blueScore = 0);
                    }),
                    const SizedBox(height: 20),
                    const Divider(color: Colors.white30),
                    const SizedBox(height: 10),
                    // タイマースタート
                    ElevatedButton(
                      onPressed: isCountdown || isRunning
                          ? null
                          : _startCountdown,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[800],
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey[700],
                        disabledForegroundColor: Colors.white38,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: const BorderSide(color: Colors.white30),
                      ),
                      child: const Text('タイマースタート'),
                    ),
                    const SizedBox(height: 10),
                    // タイマーストップ
                    ElevatedButton(
                      onPressed: isRunning || isCountdown ? _stopTimer : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[800],
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey[700],
                        disabledForegroundColor: Colors.white38,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: const BorderSide(color: Colors.white30),
                      ),
                      child: const Text('タイマーストップ'),
                    ),
                    const SizedBox(height: 10),
                    // タイマー設定
                    ElevatedButton(
                      onPressed: _showTimerSettingsDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[800],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: const BorderSide(color: Colors.white30),
                      ),
                      child: Text('タイマー設定 (現在 ${_formatTime(timeRemaining)})'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _resetTimer,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                      child: const Text('タイマーリセット'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreButton(String label, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 16)),
    );
  }
}
