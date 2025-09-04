import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_breach_app/core/widgets/core_bottom_nav.dart';


class WritePage extends ConsumerStatefulWidget {
  const WritePage({Key? key}) : super(key: key);

  @override
  ConsumerState<WritePage> createState() => _WritePageState();
}

class _WritePageState extends ConsumerState<WritePage> {
  static const Color kAccent = Color(0xFF8310F9);

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  int _navIndex = 1; 
  bool _isPublishing = false;
  bool _isSaving = false;
  bool _bold = false;
  bool _italic = false;
  final int _maxChars = 2000;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (_bodyController.text.trim().isEmpty &&
        _titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please write something before publishing')),
      );
      return;
    }

    setState(() => _isPublishing = true);

    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;
    setState(() => _isPublishing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Published successfully')),
    );

  }

  Future<void> _saveDraft() async {
    setState(() => _isSaving = true);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft saved')),
    );
  }




  Widget _buildToolbar() {
    return Row(
      children: [
        IconButton(
          onPressed: () => setState(() => _bold = !_bold),
          icon: Icon(Icons.format_bold,
              color: _bold ? kAccent : Colors.grey[700]),
          tooltip: 'Bold',
        ),
        IconButton(
          onPressed: () => setState(() => _italic = !_italic),
          icon: Icon(Icons.format_italic,
              color: _italic ? kAccent : Colors.grey[700]),
          tooltip: 'Italic',
        ),
        IconButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Add image (not implemented)')),
            );
          },
          icon: Icon(Icons.image, color: Colors.grey[700]),
          tooltip: 'Add image',
        ),
        const Spacer(),
        Text(
          '${_bodyController.text.length} / $_maxChars',
          style: TextStyle(color: Colors.grey[600], fontSize: 13),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardRadius = BorderRadius.circular(12.0);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Write',
              style: TextStyle(fontWeight: FontWeight.w700)),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: kAccent),
          actions: [
            TextButton.icon(
              onPressed: _isSaving ? null : _saveDraft,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Draft'),
              style: TextButton.styleFrom(
                foregroundColor: kAccent,
                textStyle: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        bottomNavigationBar: CoreBottomNav(),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              children: [
                Material(
                  elevation: 0,
                  borderRadius: cardRadius,
                  child: TextField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      hintText: 'Title',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: cardRadius,
                        borderSide:
                            const BorderSide(color: kAccent, width: 1.5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: cardRadius,
                        borderSide:
                            BorderSide(color: Colors.grey.shade300, width: 1),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

            
                _buildToolbar(),
                const SizedBox(height: 8),

                
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: cardRadius,
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: 300),
                        child: IntrinsicHeight(
                          child: TextField(
                            controller: _bodyController,
                            maxLines: null,
                            minLines: 12,
                            maxLength: _maxChars,
                            keyboardType: TextInputType.multiline,
                            style: TextStyle(
                              fontSize: 15,
                              fontStyle:
                                  _italic ? FontStyle.italic : FontStyle.normal,
                              fontWeight:
                                  _bold ? FontWeight.w600 : FontWeight.w400,
                              height: 1.45,
                            ),
                            decoration: const InputDecoration(
                              hintText:
                                  'Share your story, ideas or a quick thought...',
                              border: InputBorder.none,
                              counterText: '',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isPublishing ? null : _saveDraft,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.archive_outlined),
                        label: const Text('Save Draft'),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: kAccent.withOpacity(0.15)),
                          foregroundColor: kAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isPublishing ? null : _publish,
                        icon: _isPublishing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.send),
                        label: Text(
                          _isPublishing ? 'Publishing...' : 'Publish',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
