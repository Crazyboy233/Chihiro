import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../widgets/app_icon.dart';
import '../../models/category.dart';
import '../../providers/category_provider.dart';

class CategoryListScreen extends StatelessWidget {
  const CategoryListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('分类管理'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '支出'),
              Tab(text: '收入'),
            ],
          ),
        ),
        body: Consumer<CategoryProvider>(
          builder: (context, provider, child) {
            return TabBarView(
              children: [
                _buildCategoryList(context, provider.expenseCategories),
                _buildCategoryList(context, provider.incomeCategories),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCategoryList(BuildContext context, List<Category> categories) {
    final t = context.tokens;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: categories.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final category = categories[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.line),
            boxShadow: t.shadowCard,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AppIcon(
                  AppIcons.categoryIconName(category.name),
                  size: 20,
                  color: t.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: t.ink,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
