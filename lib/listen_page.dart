import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class ListenPage extends StatefulWidget {
  const ListenPage({super.key});

  @override
  State<ListenPage> createState() => _ListenPageState();
}

class _ListenPageState extends State<ListenPage> {
  final List<Map<String, dynamic>> _messages = [];
  WebSocketChannel? _channel;
  bool _isConnected = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _connectToReverb();
  }

  void _connectToReverb() {
    // GANTI INI DENGAN IP PC KAMU!
    const String host = '192.168.0.107'; // UBAH INI!!!

    final wsUrl = Uri.parse(
      'ws://$host:8080/app/4rsantubd0qxijspnyk8?protocol=7&client=dart&version=1.0',
    );

    print('Connecting to: $wsUrl'); // LIHAT DI CONSOLE FLUTTER

    _channel = WebSocketChannel.connect(wsUrl);

    // Subscribe
    _channel!.sink.add(
      jsonEncode({
        "event": "pusher:subscribe",
        "data": {"channel": "channel-message"},
      }),
    );

    _channel!.stream.listen(
      (data) {
        final packet = jsonDecode(data);
        print('Received: $packet'); // LIHAT DI CONSOLE

        if (packet['event'] == 'pusher:connection_established') {
          setState(() => _isConnected = true);
        }

        if (packet['event'] == 'listen-message') {
          // BISA TANPA TITIK DEPAN
          final payload = jsonDecode(packet['data']);
          setState(() {
            _messages.add({
              'text': payload['text'] ?? payload['message'] ?? '???',
              'user': payload['user'] ?? 'Server',
              'time': _now(),
            });
          });
          _scrollToBottom();
        }
      },
      onError: (e) => print('WS Error: $e'),
      onDone: () => setState(() => _isConnected = false),
    );
  }

  String _now() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reverb Listener (web_socket_channel)'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(_isConnected ? Icons.circle : Icons.circle_outlined,
                    color: _isConnected ? Colors.green : Colors.red, size: 16),
                const SizedBox(width: 8),
                Text(_isConnected ? 'Online' : 'Offline'),
              ],
            ),
          ),
        ],
      ),
      body: _messages.isEmpty
          ? const Center(child: Text('Menunggu pesan dari Laravel Reverb...'))
          : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.deepPurple,
                      child: Text(m['user'][0].toString().toUpperCase()),
                    ),
                    title: Text(m['user'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(m['text']),
                    trailing: Text(m['time'], style: const TextStyle(fontSize: 11)),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        onPressed: () => setState(() => _messages.clear()),
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}