import 'package:flutter_test/flutter_test.dart';
import 'package:hospital_de_celulares/domain/analizador_texto_dispositivo.dart';

void main() {
  const analizador = AnalizadorTextoDispositivo();

  group('AnalizadorTextoDispositivo', () {
    test('Samsung Galaxy A52s 5G desde ajustes/etiqueta', () {
      final r = analizador.analizar('''
SAMSUNG
Galaxy A52s 5G
Modelo: SM-A528B/DS
IMEI: 356938035643809
''');
      expect(r.marca, 'Samsung');
      expect(r.modelo, 'Galaxy A52s 5G');
    });

    test('Etiqueta con código de modelo SM-A528B/DS sin nombre comercial', () {
      final r = analizador.analizar('''
SAMSUNG
Modelo: SM-A528B/DS
IMEI: 356938035643809
''');
      expect(r.marca, 'Samsung');
      expect(r.modelo, 'SM-A528B/DS');
    });

    test('iPhone 13 Pro Max', () {
      final r = analizador.analizar('Apple iPhone 13 Pro Max 256 GB');
      expect(r.marca, 'Apple');
      expect(r.modelo, 'iPhone 13 Pro Max');
    });

    test('Xiaomi Redmi Note 12 con capacidad y color', () {
      final r = analizador.analizar(
        'Xiaomi Redmi Note 12 128GB Negro Smartphone',
      );
      expect(r.marca, 'Xiaomi');
      expect(r.modelo, 'Redmi Note 12');
    });

    test('Motorola Moto G Power', () {
      final r = analizador.analizar('Motorola Moto G Power (2022)');
      expect(r.marca, 'Motorola');
      expect(r.modelo, 'Moto G Power');
    });

    test('Impresora HP LaserJet', () {
      final r = analizador.analizar('HP LaserJet Pro M404dn Impresora láser');
      expect(r.marca, 'HP');
      expect(r.modelo, 'LaserJet Pro M404dn');
    });

    test('Impresora Epson EcoTank', () {
      final r = analizador.analizar('Epson EcoTank L3250');
      expect(r.marca, 'Epson');
      expect(r.modelo, 'EcoTank L3250');
    });

    test('Impresora Brother', () {
      final r = analizador.analizar('Brother DCP-L2550DW');
      expect(r.marca, 'Brother');
      expect(r.modelo, 'DCP-L2550DW');
    });

    test('Parlante JBL Flip 6', () {
      final r = analizador.analizar('JBL Flip 6 Portable Bluetooth Speaker');
      expect(r.marca, 'JBL');
      expect(r.modelo, 'Flip 6');
    });

    test('Parlante Bose SoundLink', () {
      final r = analizador.analizar('Bose SoundLink Flex Bluetooth');
      expect(r.marca, 'Bose');
      expect(r.modelo, 'SoundLink Flex');
    });

    test('Laptop Dell XPS con especificaciones', () {
      final r = analizador.analizar(
        'Dell XPS 13 9310 Intel Core i7 16GB SSD 512GB Windows 11',
      );
      expect(r.marca, 'Dell');
      expect(r.modelo, 'XPS 13 9310');
    });

    test('Laptop Lenovo ThinkPad', () {
      final r = analizador.analizar('Lenovo ThinkPad X1 Carbon Gen 9 16GB');
      expect(r.marca, 'Lenovo');
      expect(r.modelo, 'ThinkPad X1 Carbon Gen 9');
    });

    test('Etiqueta explícita Marca/Modelo', () {
      final r = analizador.analizar('Marca: Samsung\nModelo: Galaxy S22 Ultra');
      expect(r.marca, 'Samsung');
      expect(r.modelo, 'Galaxy S22 Ultra');
    });

    test('Marca desconocida etiquetada y modelo etiquetado', () {
      final r = analizador.analizar('Marca: Nobleclick\nModelo: X100 Pro');
      expect(r.marca, 'Nobleclick');
      expect(r.modelo, 'X100 Pro');
    });

    test('Texto vacío o sin datos no detecta nada', () {
      expect(analizador.analizar('').hayDeteccion, isFalse);
      expect(analizador.analizar('Hola mundo').hayDeteccion, isFalse);
    });
  });
}
