import 'package:flutter/material.dart';

import '../models/character.dart';
import '../widgets/character_text_page.dart';

/// 角色语音页：展示 `assets/voices/<角色名>_语音.md`。
///
/// 正文与标题直接复用详情页的排版（[CharacterTextPage]），
/// 因此故事页与语音页的阅读观感完全一致。
class CharacterVoicePage extends StatelessWidget {
  const CharacterVoicePage({super.key, required this.character});

  final Character character;

  /// 旅行者语音稿里两位说话人的姓名颜色。
  ///
  /// 旅行者取岩元素标准色、派蒙取冰元素标准色（见 AGENTS.md 5.1）；
  /// 只染行首「旅行者：」「派蒙：」这几个字，正文中的同名文字仍是白色。
  static const Map<String, Color> _travelerSpeakerColors = <String, Color>{
    '旅行者': Color(0xFFCC9046), // 岩元素
    '派蒙': Color(0xFF35AACC), // 冰元素
  };

  /// 给台词行首的说话人姓名取色；未登记的角色返回 null。
  ///
  /// 主角自身一律取 [Character.elementColor]，保证元素色只有一个来源；
  /// 长生 / 奥兹 / 派蒙不是可选角色，无法从 [Character] 取值，
  /// 因此它们的元素色集中写在这里（AGENTS.md 5.1 的同一处例外）。
  static Map<String, Color>? _speakerColorsFor(Character character) {
    switch (character.zhName.trim()) {
      case '白术':
        return <String, Color>{
          '白术': character.elementColor, // 草元素
          '长生': const Color(0xFFCC9046), // 岩元素
        };
      case '菲谢尔':
        return <String, Color>{
          '菲谢尔': character.elementColor, // 雷元素
          '奥兹': const Color(0xFF35AACC), // 冰元素
        };
      default:
        break;
    }

    // 空 / 荧共用同一份双人对话稿，需要突出说话人；其他角色返回 null，
    // 渲染路径与改动前完全一致。
    return character.isTraveler ? _travelerSpeakerColors : null;
  }

  @override
  Widget build(BuildContext context) {
    return CharacterTextPage(
      character: character,
      assetPath: character.voiceAssetPath,
      loadingLabel: '正在载入语音…',
      emptyLabel: '语音未收录',
      backButtonKey: const Key('character-voice-back-button'),
      speakerColors: _speakerColorsFor(character),
    );
  }
}
