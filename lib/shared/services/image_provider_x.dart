import 'dart:convert';
import 'package:flutter/material.dart';

ImageProvider? imageProviderFromDataUrl(String? s) {
  if (s == null || s.isEmpty) return null;

  // data:image/...;base64,xxxxx
  if (s.startsWith('data:image/')) {
    final comma = s.indexOf(',');
    if (comma == -1) return null;
    final b64 = s.substring(comma + 1);
    final bytes = base64Decode(b64);
    return MemoryImage(bytes);
  }

  // Soporte por si algún día guardas http(s)
  if (s.startsWith('http://') || s.startsWith('https://')) {
    return NetworkImage(s);
  }

  return null;
}
