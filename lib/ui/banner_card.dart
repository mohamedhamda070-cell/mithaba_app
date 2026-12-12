import 'package:flutter/material.dart';

import '../services/remote_service.dart';
import 'theme.dart';

class BannerCard extends StatelessWidget {
  const BannerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ValueListenableBuilder<BannerInfo>(
      valueListenable: RemoteService.banner,
      builder: (context, b, _) {
        if (b.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), u(context, 6), u(context, 16), 0),
          child: Container(
            padding: EdgeInsets.all(u(context, 12)),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(u(context, 14)),
              gradient: LinearGradient(colors: [
                p.gold.withValues(alpha: 0.14),
                p.teal.withValues(alpha: 0.10),
              ]),
              border: Border.all(color: p.gold.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                if (b.imageUrl != null && b.imageUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(u(context, 9)),
                    child: Image.network(
                      b.imageUrl!,
                      width: u(context, 40),
                      height: u(context, 40),
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Icon(Icons.campaign_outlined,
                          size: u(context, 17), color: p.gold),
                    ),
                  )
                else
                  Icon(Icons.campaign_outlined,
                      size: u(context, 17), color: p.gold),
                SizedBox(width: u(context, 9)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (b.title.isNotEmpty)
                        Text(b.title,
                            style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: u(context, 12.5),
                                fontWeight: FontWeight.w800,
                                color: p.text)),
                      if (b.body.isNotEmpty)
                        Text(b.body,
                            style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: u(context, 10.5),
                                height: 1.5,
                                color: p.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
