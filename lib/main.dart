import 'dart:io';
import 'dart:typed_data';

import 'package:dart_vlc/dart_vlc.dart';
import 'package:file_cache/file_cache.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

void main() async {
  DartVLC.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  FileCache? fileCache;
  File? preloadedFile;
  late Player player;
  Media? media;
  int? duration; //in ms
  bool isPlaying = false;
  bool looping = false;
  bool loading = false;
  @override
  void initState() {
    super.initState();
    initPlayer();
  }

  Future<void> initPlayer() async {
    setState(() {
      loading = true;
    });
    player = Player(id: 1);
    await preloadFile('https://disk.sample.cat/samples/mp4/1416529-sd_960_540_30fps.mp4');
    if (preloadedFile != null) {
      media = Media.file(preloadedFile!, parse: true);
      player.open(
        media!,
        autoStart: false,
      );
      duration = int.tryParse(media?.metas['duration'] ?? '');
    }

    player.playbackStream.listen((PlaybackState event) {
      if (looping && !event.isPlaying) {
        _play();
      } else {
        setState(() {
          isPlaying = event.isPlaying;
        });
      }
    });

    _play(); //autoStart

    setState(() {
      loading = false;
    });
  }

  Future<void> preloadFile(String url) async {
    fileCache = await FileCache.fromDefault();
    Uint8List bytes = await fileCache!.getBytes(url);
    final String fileName = p.basename(url.split('?').first);
    final dir = await getTemporaryDirectory();
    final filePath = '${dir.path}/$fileName';

    // Create the file and write the bytes
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);
    preloadedFile = file;
  }

  void _stop() {
    setState(() {
      looping = false;
    });
    player.stop();
  }

  void _play() {
    setState(() {
      looping = true;
    });
    player.play();
    int from = 0;
    if (duration != null && duration! > 0) {
      final DateTime now = DateTime.now().toUtc();
      final DateTime midnight = DateTime(now.year, now.month, now.day, 0, 0, 0, 0, 0);
      final Duration diff = now.difference(midnight);
      from = diff.inMilliseconds % (duration ?? 1);
    }
    debugPrint('From: $from');
    player.seek(Duration(milliseconds: from));
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
        appBar: AppBar(
          // TRY THIS: Try changing the color here to a specific color (to
          // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
          // change color while the other colors stay the same.
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          // Here we take the value from the MyHomePage object that was created by
          // the App.build method, and use it to set our appbar title.
          title: Text(widget.title),
        ),
        body: Center(
          // Center is a layout widget. It takes a single child and positions it
          // in the middle of the parent.
          child: (loading)?const CircularProgressIndicator():Video(
            player: player,
            scale: 1.0, // default
            showControls: true, // default
          ),
        ),
        floatingActionButton: FloatingActionButton(
          child: (loading)?const CircularProgressIndicator():(isPlaying) ? const Icon(Icons.pause) : const Icon(Icons.play_arrow),
          onPressed: () {
            if(loading){
              return;
            }
            if (isPlaying) {
              _stop();
            } else {
              _play();
            }
          },
        ));
  }
}
