import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/community_api.dart';

const _accentStart = Color(0xFF7C6EFA);
const _colorAmber = Color(0xFFF59E0B);
const _colorTeal = Color(0xFF06B6D4);
const _colorGreen = Color(0xFF10B981);

class CreatePostSheet extends StatefulWidget {
  final String token;
  final VoidCallback onPosted;

  const CreatePostSheet({
    super.key,
    required this.token,
    required this.onPosted,
  });

  @override
  State<CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<CreatePostSheet> {
  final _textCtrl = TextEditingController();
  String _postType = 'general';
  String? _imageBase64;
  bool _posting = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 75,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final ext = picked.path.split('.').last.toLowerCase();
    final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
    setState(() {
      _imageBase64 = 'data:$mime;base64,${base64Encode(bytes)}';
    });
  }

  Future<void> _submit() async {
    if (_textCtrl.text.trim().isEmpty && _imageBase64 == null) return;
    setState(() => _posting = true);
    final ok = await CommunityApi.createPost(
      widget.token,
      content: _textCtrl.text.trim().isNotEmpty ? _textCtrl.text.trim() : null,
      imageUrl: _imageBase64,
      postType: _postType,
    );
    if (!mounted) return;
    setState(() => _posting = false);
    if (ok) {
      widget.onPosted();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create post. Try again.')),
      );
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? const Color(0xFF1E1E2E) : Colors.white;
    final iconBg = isDark ? const Color(0xFF252535) : const Color(0xFFF0F0F5);
    final textPrimary = isDark
        ? const Color(0xDEFFFFFF)
        : const Color(0xFF111111);
    final textSecondary = isDark
        ? const Color(0x99FFFFFF)
        : const Color(0x99000000);
    final textCaption = isDark
        ? const Color(0x55FFFFFF)
        : const Color(0x55000000);
    final divider = isDark ? const Color(0x0FFFFFFF) : const Color(0x14000000);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: BoxDecoration(
        color: card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Share with the community',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _TypeChip(
                      label: 'General',
                      icon: Icons.article_rounded,
                      color: _accentStart,
                      selected: _postType == 'general',
                      onTap: () => setState(() => _postType = 'general'),
                    ),
                    const SizedBox(width: 8),
                    _TypeChip(
                      label: 'Achievement',
                      icon: Icons.emoji_events_rounded,
                      color: _colorAmber,
                      selected: _postType == 'achievement',
                      onTap: () => setState(() => _postType = 'achievement'),
                    ),
                    const SizedBox(width: 8),
                    _TypeChip(
                      label: 'Transformation',
                      icon: Icons.compare_rounded,
                      color: _colorTeal,
                      selected: _postType == 'transformation',
                      onTap: () => setState(() => _postType = 'transformation'),
                    ),
                    const SizedBox(width: 8),
                    _TypeChip(
                      label: 'Workout',
                      icon: Icons.fitness_center_rounded,
                      color: _colorGreen,
                      selected: _postType == 'workout',
                      onTap: () => setState(() => _postType = 'workout'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _textCtrl,
                maxLines: 4,
                minLines: 2,
                style: TextStyle(color: textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: "What's on your mind?",
                  hintStyle: TextStyle(color: textCaption),
                  filled: true,
                  fillColor: iconBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_imageBase64 != null)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        base64Decode(_imageBase64!.split(',').last),
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => setState(() => _imageBase64 = null),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.image_rounded,
                            color: _accentStart,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Photo',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    height: 40,
                    child: FilledButton(
                      onPressed: _posting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _accentStart,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _posting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Post',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.25),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
