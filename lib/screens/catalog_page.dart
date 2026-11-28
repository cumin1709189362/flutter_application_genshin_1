import 'package:flutter/material.dart';

import '../widgets/aurora_background.dart';
import '../widgets/solid_gradient_button.dart';
import 'character_list_page.dart';
import 'other_list_page.dart';

/// 国家 / 地区条目。
class _Nation {
  const _Nation({
    required this.nameZh,
    required this.nameEn,
    required this.color,
  });

  final String nameZh;
  final String nameEn;

  /// 国家主题淡彩色，用于玻璃染色与辉光。
  final Color color;
}

/// 八个国家 / 地区及其主题色。
///
/// alreadyTODO: 下面每个 Color 都是占位用的“淡彩”主题色，
/// 后续替换具体 Hex 值时只需修改对应行即可。
const List<_Nation> _nations = <_Nation>[
  _Nation(nameZh: '蒙德', nameEn: 'Mondstadt', color: Color(0xFF359697)),
  _Nation(nameZh: '璃月', nameEn: 'Liyue', color: Color(0xFFCC9046)),
  _Nation(nameZh: '稻妻', nameEn: 'Inazuma', color: Color(0xFF6957C2)),
  _Nation(nameZh: '须弥', nameEn: 'Sumeru', color: Color(0xFF64A038)),
  _Nation(nameZh: '枫丹', nameEn: 'Fontaine', color: Color(0xFF498FCC)),
  _Nation(nameZh: '纳塔', nameEn: 'Natlan', color: Color(0xFFEC4923)),
  _Nation(nameZh: '挪德卡莱', nameEn: 'Nod-Krai', color: Color(0xFFC7B8E8)),
  _Nation(nameZh: '至冬', nameEn: 'Snezhnaya', color: Color(0xFF35AACC)),
];

/// 目录页：双列黄金比例网格，展示八个国家入口。
class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  static const double _gap = 10.0;

  void _openCharacterList(BuildContext context, _Nation nation) {
    _pushWithTransition(context, CharacterListPage(countryName: nation.nameZh));
  }

  /// 进入“特殊角色”列表页。
  void _openOtherList(BuildContext context) {
    _pushWithTransition(context, const OtherListPage());
  }

  /// 国家 / 特殊角色列表共用的转场。
  ///
  /// 使用普通的 Navigator.push 保留路由栈，
  /// 返回键 / 安卓侧滑返回手势可以正常 pop 当前自定义转场。
  void _pushWithTransition(BuildContext context, Widget page) {
    // 转场进行中时防止重复推入页面。
    final ModalRoute<dynamic>? currentRoute = ModalRoute.of(context);
    if (currentRoute != null && !currentRoute.isCurrent) {
      return;
    }

    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 650),
        reverseTransitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (context, animation, secondaryAnimation) {
          return page;
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // 角色列表页淡入。
          final Animation<double> fadeIn = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOut,
          );

          // 详情页压栈时（secondaryAnimation 0 → 1），角色列表页
          // 放大至全屏并逐渐淡出，形成“进入角色”的纵深感。
          final Animation<double> scaleUp = Tween<double>(begin: 1.0, end: 1.18)
              .animate(
                CurvedAnimation(
                  parent: secondaryAnimation,
                  curve: Curves.easeInOutCubic,
                ),
              );
          final Animation<double> fadeOut = Tween<double>(begin: 1.0, end: 0.0)
              .animate(
                CurvedAnimation(
                  parent: secondaryAnimation,
                  curve: Curves.easeInOut,
                ),
              );

          return FadeTransition(
            opacity: fadeIn,
            child: ScaleTransition(
              scale: scaleUp,
              child: FadeTransition(opacity: fadeOut, child: child),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[_buildBackground(context), _buildContent(context)],
      ),
    );
  }

  /// 背景层：只随转场淡入，绝不平移。
  ///
  /// 每个页面都有一份自己的 [AuroraBackground]，新实例从进度 0 开始，
  /// 与首页运行到一半的极光相位不同；整页硬切会看到背景跳变，
  /// 因此用淡入让两个实例交叉过去。平移则一律交给内容层。
  Widget _buildBackground(BuildContext context) {
    final Animation<double>? routeAnimation = ModalRoute.of(context)?.animation;
    if (routeAnimation == null) {
      return const AuroraBackground();
    }
    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: routeAnimation, curve: Curves.easeInOut),
      ),
      child: const AuroraBackground(),
    );
  }

  /// 内容层：只有文字与图标参与滑动。
  ///
  /// 滑入动画取路由自身的 animation：路由只负责时长，页面内部把滑动
  /// 限制在内容上，背景得以保持固定。
  Widget _buildContent(BuildContext context) {
    final Animation<double>? routeAnimation = ModalRoute.of(context)?.animation;
    final Widget content = SafeArea(
      child: Column(
        children: <Widget>[
          // 顶部标题：与首页相同的辉光，字号更小。
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
            child: Text(
              'Genshin Impact Characters',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w300,
                height: 1.2,
                letterSpacing: 1.2,
                shadows: <Shadow>[
                  Shadow(
                    color: Colors.white.withValues(alpha: 0.85),
                    blurRadius: 32,
                  ),
                  Shadow(
                    color: Colors.white.withValues(alpha: 0.45),
                    blurRadius: 64,
                  ),
                  Shadow(
                    color: const Color(0xFF7FB6FF).withValues(alpha: 0.35),
                    blurRadius: 100,
                  ),
                ],
              ),
            ),
          ),
          // 中间留白，把下方的网格强行推到屏幕最底部。
          const Spacer(),
          // “特殊角色”入口：与右侧列国家卡片同宽同高，紧贴 GridView 上方右对齐。
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              // GridView 左右各有 10 内边距，两列之间再留 10 间距，
              // 因此单张卡片宽度 = (可用宽度 - 3 * gap) / 2。
              final double cardWidth = (constraints.maxWidth - _gap * 3) / 2;
              return Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: _gap, right: _gap),
                  child: SizedBox(
                    width: cardWidth,
                    // 与 GridView 的 childAspectRatio 完全一致。
                    height: cardWidth / 1.618,
                    child: SolidGradientButton(
                      onTap: () => _openOtherList(context),
                      semanticLabel: '特殊角色 SPECIAL',
                      backgroundColor: Colors.grey,
                      backgroundOpacity: 0.35,
                      borderColor: Colors.grey.withValues(alpha: 0.6),
                      borderRadius: 22,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
                      // 微弱的投影，避免灰色卡片在极光背景上显得发飘。
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                width: 16,
                                height: 1,
                                color: Colors.grey.withValues(alpha: 0.8),
                              ),
                              const Spacer(),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.grey.withValues(alpha: 0.95),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: Colors.grey.withValues(alpha: 0.7),
                                      blurRadius: 12,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // 与国家卡片一致：大字中文在上，小字英文在下。
                          Text(
                            '特殊角色',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w400,
                              height: 1.0,
                              letterSpacing: 2.5,
                              shadows: <Shadow>[
                                Shadow(
                                  color: Colors.grey.withValues(alpha: 0.55),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'SPECIAL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              height: 1.0,
                              letterSpacing: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(_gap),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              // 严格使用黄金比例。
              childAspectRatio: 1.618,
              crossAxisSpacing: _gap,
              mainAxisSpacing: _gap,
            ),
            itemCount: _nations.length,
            itemBuilder: (context, index) {
              final _Nation nation = _nations[index];
              return SolidGradientButton(
                onTap: () => _openCharacterList(context, nation),
                semanticLabel: '${nation.nameZh} ${nation.nameEn}',
                backgroundColor: nation.color,
                borderColor: nation.color.withValues(alpha: 0.6),
                borderRadius: 22,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        // 左上细线 + 右上发光圆点，作为极简装饰。
                        Container(
                          width: 16,
                          height: 1,
                          color: Color.lerp(
                            Colors.white,
                            nation.color,
                            0.45,
                          )!.withValues(alpha: 0.8),
                        ),
                        const Spacer(),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: nation.color.withValues(alpha: 0.95),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: nation.color.withValues(alpha: 0.7),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      nation.nameZh,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w400,
                        height: 1.0,
                        letterSpacing: 2.5,
                        shadows: <Shadow>[
                          Shadow(
                            color: nation.color.withValues(alpha: 0.55),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      nation.nameEn.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        height: 1.0,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          // 距底部 Home Indicator 再留一点呼吸空间。
          const SizedBox(height: 8),
        ],
      ),
    );

    if (routeAnimation == null) {
      return content;
    }
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: routeAnimation, curve: Curves.easeIn)),
      child: content,
    );
  }
}
