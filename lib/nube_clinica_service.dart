import 'dart:io';
import 'dart:typed_data';
import 'package:minio/minio.dart';
import 'package:path/path.dart' as p;

class NubeClinicaService {
  // 1. Configuramos el puente encriptado hacia tu bucket en Ohio
  static final minio = Minio(
    endPoint: 's3.us-east-2.amazonaws.com',
    accessKey: 'AQUI_VA_TU_ACCESS_KEY', // <-- Tu Access Key
    secretKey: 'AQUI_VA_TU_ACCESS_KEY', // <-- Tu Secret Key
    region: 'us-east-2',
  );

  static Future<String?> guardarFotografia(File imagen) async {
    try {
      print('Iniciando transmisión segura a AWS S3...');

      // 2. Generamos un código único para el paciente
      String idPaciente =
          'caso_clinico_${DateTime.now().millisecondsSinceEpoch}${p.extension(imagen.path)}';
      String nombreBucket = 'isic-clinica-2026';

      // 3. Convertimos la imagen a un formato matemático (Bytes) que Amazon acepta
      Uint8List bytes = await imagen.readAsBytes();
      Stream<Uint8List> stream = Stream.value(bytes);

      // 4. Subimos la imagen usando el comando correcto de Dart (putObject)
      await minio.putObject(
        nombreBucket,
        idPaciente,
        stream,
        size: bytes.length, // Amazon necesita saber cuánto pesa la foto
      );

      print('✅ Fotografía clínica asegurada exitosamente en la nube.');
      return idPaciente;
    } catch (e) {
      print('❌ Error al subir a Amazon: $e');
      return null;
    }
  }
}
