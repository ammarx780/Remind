import 'package:remind/offline.dart';
import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

/// A standardized, premium header widget to be used across all sub-screens.
/// Provides a consistent look with a white background, centered title, 
/// and customizable actions.
class PremiumHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final String? subtitle;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final bool showBackButton;
  final Color titleColor;
  final double height;
  final bool showBottomBorder;

  const PremiumHeader({
    super.key,
    required this.title,
    this.titleWidget,
    this.subtitle,
    this.onBack,
    this.actions,
    this.showBackButton = true,
    this.titleColor = const Color(0xFF2D3142),
    this.height = 64.0,
    this.showBottomBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: showBottomBorder 
            ? Border(
                bottom: BorderSide(
                  color: Colors.grey.withOpacity( 0.1),
                  width: 1,
                ),
              )
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Title & Subtitle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (titleWidget != null)
                      titleWidget!
                    else
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: titleColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                    if (subtitle != null && titleWidget == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            color: titleColor.withOpacity( 0.6),
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Back Button
              if (showBackButton)
                Positioned(
                  left: 8,
                  child: IconButton(
                    onPressed: onBack ?? () => Navigator.pop(context),
                    splashRadius: 24,
                    icon: Icon(
                      Ionicons.chevron_back,
                      color: titleColor,
                      size: 24,
                    ),
                  ),
                ),
                
              // Actions
              if (actions != null)
                Positioned(
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: actions!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}
