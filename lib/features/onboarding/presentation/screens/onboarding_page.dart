import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/onboarding_api.dart';
import '../../../posts/data/posts_api.dart';
import '../../../posts/models/category_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({Key? key}) : super(key: key);

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final PostsApi _postsApi = PostsApi();
  final OnboardingApi _onboardingApi = OnboardingApi();

  List<CategoryEntity> _categories = [];
  final Set<int> _selectedIds = {};
  bool _loading = false; 
  bool _fetching = true;
  bool _optimisticSaving = false;
  String? _fetchError;

  static const Color breachPurple = Color(0xFF6B2BFF);

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  String _extractErrorMessage(Object e) {
    if (e is DioException) {
      final resp = e.response;
      if (resp != null && resp.data != null) {
        final d = resp.data;
        if (d is Map) {
          if (d['message'] != null) return d['message'].toString();
          if (d['error'] != null) return d['error'].toString();
        } else if (d is String) {
          return d;
        }
      }
      return e.message ?? e.toString();
    }
    return e.toString();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _fetching = true;
      _fetchError = null;
    });

    try {
      final cats = await _postsApi.fetchCategories();
      cats.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _fetching = false;
      });
    } catch (e) {
      final msg = _extractErrorMessage(e);
      if (!mounted) return;
      setState(() {
        _fetchError = msg;
        _fetching = false;
      });
    }
  }

  void _toggle(CategoryEntity cat) {
    setState(() {
      if (_selectedIds.contains(cat.id))
        _selectedIds.remove(cat.id);
      else
        _selectedIds.add(cat.id);
    });
  }

  Future<void> _onNext() async {
    if (_loading) return;

  
    final auth = ref.read(authProvider);
    final userId = auth.userId;
    final token = auth.token;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not authenticated. Please log in.')),
      );
      return;
    }

    if (_selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please choose at least one interest or Skip.')),
      );
      return;
    }


    final selectedIds =
        _selectedIds.map((e) => int.parse(e.toString())).toList();


    setState(() {
      _loading = true;
      _optimisticSaving = true;
    });

    try {
      final ok = await _onboardingApi.submitUserInterests(
        userId: userId,
        interests: selectedIds,
        authToken: token,
      );

      if (ok) {
        if (!mounted) return;
        await Future.delayed(const Duration(milliseconds: 200));
        context.go('/home');
      } else {
        if (!mounted) return;
        setState(() {
          _optimisticSaving = false;
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not save interests. Please try again.')),
        );
      }
    } catch (e) {
      final msg = _extractErrorMessage(e);
      if (!mounted) return;
      setState(() {
        _optimisticSaving = false;
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $msg')),
      );
    }
  }


  Widget? _buildCategoryAvatar(CategoryEntity cat, bool selected) {
    final iconRaw = (cat.icon ?? '').toString().trim();
    if (iconRaw.isEmpty) return null;

 
    final lower = iconRaw.toLowerCase();
    final isUrl = lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.svg');

    if (isUrl) {
      return CircleAvatar(
        radius: 14,
        backgroundColor: Colors.grey.shade100,
        backgroundImage: NetworkImage(iconRaw),
      );
    }


    return CircleAvatar(
      radius: 14,
      backgroundColor: selected ? breachPurple : Colors.grey.shade100,
      child: Text(
        iconRaw,
        style: TextStyle(fontSize: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('What are your interests?'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: BackButton(onPressed: () => Navigator.of(context).maybePop()),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 8),
            const CircleAvatar(
                radius: 36, child: Icon(Icons.account_circle, size: 48)),
            const SizedBox(height: 12),
            const Text('What are your interests?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text(
              "Select your interests and we'll recommend content you'll enjoy.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),

     
            Expanded(
              child: Center(
                child: _fetching
                    ? const CircularProgressIndicator()
                    : (_fetchError != null)
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Failed to load categories: $_fetchError',
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                  onPressed: _loadCategories,
                                  child: const Text('Retry')),
                              TextButton(
                                onPressed: () {
                                  context.go('/home');
                                },
                                child: const Text('Skip for now'),
                              )
                            ],
                          )
                        : SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: _categories.map((cat) {
                                final selected = _selectedIds.contains(cat.id);
                                return ChoiceChip(
                                  avatar: _buildCategoryAvatar(cat, selected),
                                  label: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                        minWidth: 60, maxWidth: 180),
                                    child: Text(
                                      cat.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  selected: selected,
                                  onSelected: (_) => _toggle(cat),
                                  selectedColor: breachPurple,
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  backgroundColor: Colors.white,
                                  side: BorderSide(color: Colors.grey.shade300),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                );
                              }).toList(),
                            ),
                          ),
              ),
            ),

            const SizedBox(height: 12),

            if (_optimisticSaving)
              Column(
                children: const [
                  SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Text('Saving your interests...',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  SizedBox(height: 12),
                ],
              ),

            _loading && !_optimisticSaving
                ? const CircularProgressIndicator()
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _onNext,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20.0, vertical: 14),
                        child: Text(
                          _optimisticSaving ? 'Saving...' : 'Next',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: breachPurple,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),

            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                context.go('/home');
              },
              child: const Text('Skip for later'),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
