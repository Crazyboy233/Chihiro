import 'package:flutter/material.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(
              children: [
                AppIconBtn(icon: AppIcons.chevLeft, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 10),
                Text(
                  '说明',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: t.ink,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                _section(context, icon: AppIcons.navCal, title: '联网情况', children: const [
                  _Bullet('记账、日程、打卡等核心功能均不联网，数据保存在手机本地的 SQLite 数据库中。'),
                  _Bullet('数据备份功能（导出 / 导入）只读写手机本地存储上的 JSON 文件，不经过任何服务器。'),
                  _Bullet('软件仅会通过联网获取日历节假日信息，不会使用网络做其他任何事情。'),
                ]),
                const SizedBox(height: 12),
                _section(context, icon: AppIcons.navUser, title: '数据收集情况', children: const [
                  _Bullet('不收集任何个人信息。'),
                  _Bullet('不收集设备信息。'),
                  _Bullet('不收集使用统计数据。'),
                  _Bullet('不使用任何第三方统计、分析 SDK。'),
                ]),
                const SizedBox(height: 12),
                _section(context, icon: AppIcons.db, title: '数据安全', children: const [
                  _Bullet('所有数据保存在你自己的设备上。'),
                  _Bullet('不会上传到任何云端服务器。'),
                  _Bullet('不会与其他应用共享。'),
                  _Bullet('如需保护数据安全，请在「我的 → 数据管理」中定期导出备份。'),
                  _Bullet('卸载应用或清除应用数据会导致数据丢失，请在操作前先导出备份。'),
                ]),
                const SizedBox(height: 12),
                _section(context, icon: AppIcons.book, title: '数据结构', children: const [
                  _Bullet('账单（记账记录）与「账本」绑定，切换账本会切换账单数据，不同账本的账单完全独立。'),
                  _Bullet('日程 + 打卡与「账号」绑定，切换账号会切换日程和打卡数据。'),
                  _Bullet('示例：在同一账号下创建「日常」和「旅行」两个账本，日常账单和旅行账单互不影响，但日程和打卡是共享的。'),
                ]),
                const SizedBox(height: 12),
                _section(context, icon: AppIcons.chevRight, title: '权限说明', children: const [
                  _Bullet('本应用仅申请存储权限（用于导出 / 导入备份文件）。'),
                  _Bullet('不申请定位、通讯录、相机、麦克风、通话记录等其他任何敏感权限。'),
                ]),
                const SizedBox(height: 12),
                _section(context, icon: AppIcons.doc, title: '应用信息', children: const [
                  _BulletText(label: '版本', value: 'V2.2.0'),
                  _BulletText(label: '应用名', value: 'Chihiro'),
                  _BulletText(label: '包名', value: 'com.chihiro'),
                  _BulletText(label: '数据类型', value: '账单 = 账本级 SQLite · 日程打卡 = 账号级 SQLite · JSON 备份'),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String icon,
    required String title,
    required List<Widget> children,
  }) {
    final t = context.tokens;
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: t.soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: AppIcon(icon, size: 16, color: t.primary)),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.ink),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;

  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: t.primary, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13.5, color: t.ink2, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletText extends StatelessWidget {
  final String label;
  final String value;

  const _BulletText({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 68,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: t.ink3, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13.5, color: t.ink, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
