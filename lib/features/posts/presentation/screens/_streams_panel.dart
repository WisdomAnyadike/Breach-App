import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_breach_app/core/network/websocket_service.dart';
import 'package:my_breach_app/core/widgets/core_bottom_nav.dart';

class StreamsPanel extends ConsumerStatefulWidget {
  final WebsocketService ws;
  const StreamsPanel({Key? key, required this.ws}) : super(key: key);

  @override
  ConsumerState<StreamsPanel> createState() => _StreamsPanelState();
}

class _StreamsPanelState extends ConsumerState<StreamsPanel> {
  StreamSubscription<Map<String, dynamic>>? _sub;
  StreamSubscription<bool>? _connSub;
  final List<Map<String, dynamic>> _events = [];
  final Set<String> _readEventIds = {}; 
  bool _connecting = false;
  bool _connected = false;
  String? _connError;


  static const int _maxEventsToShow = 5;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureConnected());

    _connSub = widget.ws.connectionStateStream.listen((isConnected) {
      if (!mounted) return;
      setState(() {
        _connected = isConnected;
        _connecting = false;
        if (isConnected) _connError = null;
      });
    }, onError: (err) {
      if (!mounted) return;
      setState(() {
        _connected = false;
        _connecting = false;
        _connError = err?.toString();
      });
    });

    _sub = widget.ws.eventsStream.listen((event) {
      if (!mounted) return;
      final normalized = _normalizeEvent(event);
      setState(() {
        _events.insert(0, normalized);
        if (_events.length > _maxEventsToShow) {
          _events.removeRange(_maxEventsToShow, _events.length);
        }
      });
    }, onError: (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stream error: ${err.toString()}')));
    });
  }

  Future<void> _ensureConnected() async {
    if (widget.ws.isConnected) {
      setState(() {
        _connected = true;
        _connecting = false;
      });
      return;
    }

    setState(() {
      _connecting = true;
      _connError = null;
    });

    try {
      await widget.ws.connect();
      if (!mounted) return;
      setState(() {
        _connected = true;
        _connecting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _connected = false;
        _connecting = false;
        _connError = e.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Websocket connect failed: ${e.toString()}')));
    }
  }

  Map<String, dynamic> _normalizeEvent(Map<String, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);
    String? id;
    if (map['id'] != null) id = map['id'].toString();
    if (id == null && map['postId'] != null) id = map['postId'].toString();
    if (id == null && map['data'] is Map && map['data']['id'] != null)
      id = map['data']['id'].toString();

    String? title = map['title']?.toString();
    if (title == null && map['data'] is Map)
      title = map['data']['title']?.toString();
    if (title == null && map['type'] != null) title = map['type'].toString();

    String? body = map['content']?.toString() ??
        map['body']?.toString() ??
        map['message']?.toString();
    if (body == null && map['data'] is Map) {
      body = (map['data']['content'] ??
              map['data']['body'] ??
              map['data']['message'])
          ?.toString();
    }

    String ts = map['timestamp']?.toString() ??
        map['time']?.toString() ??
        DateTime.now().toIso8601String();

    return {
      'raw': map,
      'id': id,
      'title': title,
      'body': body,
      'timestamp': ts,
    };
  }

  void _openEvent(Map<String, dynamic> e) {
    final id = e['id']?.toString();
    if (id != null && id.isNotEmpty) {
      setState(() => _readEventIds.add(id));
      context.go('/home/post/$id');
      return;
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Event payload'),
        content: SingleChildScrollView(
            child: Text(const JsonEncoder.withIndent('  ').convert(e['raw']))),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }

  Widget _buildStreamItem(Map<String, dynamic> e) {
    final id = e['id']?.toString();
    final title = e['title']?.toString() ?? 'Event';
    final body = e['body']?.toString() ?? '(no body)';
    final ts = e['timestamp']?.toString() ?? '';

    final isRead = id != null && _readEventIds.contains(id);
    String dateLabel;
    try {
      dateLabel =
          DateTime.parse(ts).toLocal().toIso8601String().split('T').first;
    } catch (_) {
      dateLabel = ts;
    }

    return InkWell(
      onTap: () => _openEvent(e),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isRead ? Colors.black54 : Colors.black),
            ),
            const SizedBox(height: 8),
            Text(body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.black54)),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('LOTA ANIDI',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54)),
                const SizedBox(width: 8),
                const Text('\u2022',
                    style: TextStyle(fontSize: 10, color: Colors.black26)),
                const SizedBox(width: 8),
                Text(dateLabel,
                    style: TextStyle(fontSize: 11, color: Colors.black54)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF6B2BFF)),
        actions: [
          _connecting
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(children: const [
                    SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Connecting')
                  ]),
                )
              : _connected
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Row(children: const [
                        Icon(Icons.wifi, color: Colors.green),
                        SizedBox(width: 6),
                        Text('Live')
                      ]),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: TextButton.icon(
                        onPressed: _connecting ? null : _ensureConnected,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ),
        ],
      ),
      bottomNavigationBar: const CoreBottomNav(),
      body: Stack(
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Streams',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
                const SizedBox(height: 6),
                Text(
                    'Discover trending content from topics you care about in real time',
                    style:
                        TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                const SizedBox(height: 12),
                Divider(color: Colors.grey.shade300, height: 1),
                const SizedBox(height: 12),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Showing latest $_maxEventsToShow events',
                      style:
                          TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: _events.isEmpty
                      ? Center(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            if (_connError != null)
                              Text('Connection error: $_connError',
                                  style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 12),
                            Text(
                                _connected
                                    ? 'No stream events yet'
                                    : 'Not connected to streams',
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontStyle: FontStyle.italic)),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _connecting ? null : _ensureConnected,
                              child: _connecting
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2)),
                                        SizedBox(width: 8),
                                        Text('Connecting...')
                                      ],
                                    )
                                  : const Text('Connect'),
                            ),
                          ]),
                        )
                      : ListView.separated(
                          itemCount: _events.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: Colors.grey.shade100),
                          itemBuilder: (context, index) {
                            final e = _events[index];
                            return _buildStreamItem(e);
                          },
                        ),
                ),
              ],
            ),
          ),
          if (_connecting)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.05),
                child: const Center(
                  child: SizedBox(
                    width: 120,
                    height: 120,
                    child: Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12))),
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 3)),
                              SizedBox(height: 12),
                              Text('Connecting...',
                                  textAlign: TextAlign.center),
                            ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
