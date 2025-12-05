// services/permission_service.dart
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class PermissionService {
  static Future<PermissionStatus> checkAndRequestCameraPermission() async {
    try {
      var status = await Permission.camera.status;
      
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }
      
      return status;
    } on PlatformException catch (e) {
      print("Platform Exception while requesting camera permission: $e");
      return PermissionStatus.denied;
    }
  }

  static Future<PermissionStatus> checkAndRequestPhotoPermission() async {
    try {
      Permission permission;
      
      if (await Permission.photos.isRestricted) {
        permission = Permission.photos;
      } else {
        permission = Permission.mediaLibrary;
      }
      
      var status = await permission.status;
      
      if (!status.isGranted) {
        status = await permission.request();
      }
      
      return status;
    } on PlatformException catch (e) {
      print("Platform Exception while requesting photo permission: $e");
      return PermissionStatus.denied;
    }
  }

  static Future<void> showPermissionDeniedDialog(BuildContext context, String permissionType) {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Permission Required"),
          content: Text("$permissionType permission is required to use this feature. Please enable it in app settings."),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                openAppSettings();
              },
              child: const Text("Open Settings"),
            ),
          ],
        );
      },
    );
  }

  static Future<bool> hasImagePickPermissions(BuildContext context) async {
    try {
      final cameraStatus = await checkAndRequestCameraPermission();
      final photoStatus = await checkAndRequestPhotoPermission();
      
      bool hasPermissions = cameraStatus.isGranted && photoStatus.isGranted;
      
      if (!hasPermissions) {
        String missingPermissions = "";
        if (!cameraStatus.isGranted) missingPermissions += "Camera";
        if (!photoStatus.isGranted) {
          if (missingPermissions.isNotEmpty) missingPermissions += " and ";
          missingPermissions += "Photos";
        }
        
        await showPermissionDeniedDialog(context, missingPermissions);
      }
      
      return hasPermissions;
    } catch (e) {
      print("Error checking permissions: $e");
      return false;
    }
  }
}