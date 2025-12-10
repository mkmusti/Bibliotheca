import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class BookCoverImg extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  const BookCoverImg({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: _buildImage(),
    );
  }

  Widget _buildImage() {
    // 1. Resim URL'i yoksa veya boşsa -> DEFAULT RESİM
    if (url == null || url!.isEmpty) {
      return Image.asset(
        'assets/default_cover.png',
        width: width,
        height: height,
        fit: fit,
      );
    }

    // 2. Resim İnternetten geliyorsa (http) -> CACHED NETWORK IMAGE
    if (url!.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url!,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) => Container(
            width: width,
            height: height,
            color: Colors.grey[850],
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFBB86FC)))
        ),
        errorWidget: (context, url, error) => Image.asset(
          'assets/default_cover.png', // Hata olursa da default göster
          width: width,
          height: height,
          fit: fit,
        ),
      );
    }

    // 3. Resim Telefondan geliyorsa (Yerel Dosya) -> FILE IMAGE
    return Image.file(
      File(url!),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/default_cover.png', // Dosya bulunamazsa default göster
          width: width,
          height: height,
          fit: fit,
        );
      },
    );
  }
}