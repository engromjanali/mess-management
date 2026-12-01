import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Dropdown item row with the member's profile avatar leading their name,
/// shared by every member picker (deposit, cost, meal, leadership).
///
/// [IntrinsicWidth] lets the inner flex resolve whether the dropdown measures
/// the item with unbounded width or pins it to the field's width, so long
/// names ellipsize instead of overflowing.
class MemberDropdownItem extends StatelessWidget {
  const MemberDropdownItem({required this.name, this.photoUrl, this.subtitle, this.style, super.key});

  final String name;
  final String? photoUrl;

  /// Secondary text shown after the name (e.g. the member's email).
  final String? subtitle;

  /// Text style for the name/subtitle line; defaults to the theme's body text.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final label = (subtitle == null || subtitle!.trim().isEmpty) ? name : '$name · $subtitle';
    return IntrinsicWidth(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppUserAvatar(name: name, photoUrl: photoUrl, radius: 12),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
        ],
      ),
    );
  }
}
