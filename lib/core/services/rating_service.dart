import 'package:flutter/material.dart';

class RatingService {
  static void showRating(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please share your feedback 🙌'),
      ),
    );
  }
}