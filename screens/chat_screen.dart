import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;

class ChatScreen extends StatefulWidget {
  final String username;
  final String token;

  const ChatScreen({super.key, required this.username, required this.token});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late IO.Socket socket;
  final TextEditingController textCtrl = TextEditingController();
  static const String HOST = "http://10.0.2.2:3000";
  List<dynamic> messages = [];
  bool loading = true;
  bool submitting = false;

  static const String SOCKET_URL = "http://10.0.2.2:4000";

  @override
  void initState() {
    super.initState();
    connectSocket();
  }

  void showMsg(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void connectSocket() {
    socket = IO.io(
      SOCKET_URL,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': widget.token})
          .setQuery({'username': widget.username})
          .build(),
    );

    socket.onConnect((_) {
      debugPrint("✅ Connected to socket");
    });

    // socket.on("messages", (data) {
    //   setState(() {
    //     messages.clear();
    //     messages.addAll(List<Map<String, dynamic>>.from(data));
    //   });
    // });

    socket.on("new-message-from-back", (msg) {
      setState(() {
        messages.add(Map<String, dynamic>.from(msg));
      });
    });

    socket.onDisconnect((_) {
      debugPrint("❌ Socket disconnected");
    });

    loadMessages();
  }

  void sendMessage() {
    final text = textCtrl.text.trim();
    if (text.isEmpty) return;

    socket.emit("new-message", {"user": widget.username, "text": text});

    textCtrl.clear();
  }

  Future<void> loadMessages() async {
    final uri = Uri.parse("$HOST/messages");
    try {
      final res = await http.get(uri);

      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() {
          messages = jsonDecode(res.body)['data'] ?? [];
          loading = false;
        });
      } else {
        showMsg("Failed to load messages: ${res.statusCode}");
      }
    } catch (e) {
      showMsg("An error occurred: $e");
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    socket.dispose();
    textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Chat")),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            /// MENSAJES
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(color: Colors.black),
                          children: [
                            TextSpan(
                              text: "${msg['username']}: ",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(text: msg['text']),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 10),

            /// INPUT + BOTÓN
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: textCtrl,
                    decoration: const InputDecoration(hintText: "Escribe..."),
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: sendMessage,
                  child: const Text("Enviar"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
