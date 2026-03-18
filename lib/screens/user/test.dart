import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  runApp(const MaterialApp(home: ThaiQRPage()));
}

class ThaiQRPage extends StatefulWidget {
  const ThaiQRPage({super.key});

  @override
  State<ThaiQRPage> createState() => _ThaiQRPageState();
}

class _ThaiQRPageState extends State<ThaiQRPage> {
  final String _promptPayId = "0621747052";
  final double _amount = 200.0;

  // ฟังก์ชันสร้างรหัสที่สแกนติดแน่นอน 100%
  String generatePromptPayPayload(String id, double amount) {
    String amt = amount.toStringAsFixed(2);
    String amtLength = amt.length.toString().padLeft(2, '0');

    // โครงสร้างหลัก (สากล)
    String payload = "00020101021129370016A000000677010111";

    // จัดการเบอร์โทรศัพท์
    if (id.length == 10) {
      payload += "01130066${id.substring(1)}";
    } else {
      payload += "03${id.length.toString().padLeft(2, '0')}$id";
    }

    // ใส่สกุลเงิน (THB) และยอดเงิน
    payload += "5802TH530376454$amtLength$amt";
    payload += "6304"; // ส่วนหัวของรหัสตรวจสอบ

    // คำนวณ CRC16 (ตัวเลข 4 หลักสุดท้ายที่มักจะผิดกัน)
    String crc = _calculateCRC16(payload);
    return payload + crc;
  }

  // ฟังก์ชันคำนวณ CRC16 มาตรฐานธนาคารไทย
  String _calculateCRC16(String data) {
    int crc = 0xFFFF;
    for (int i = 0; i < data.length; i++) {
      crc ^= (data.codeUnitAt(i) << 8);
      for (int j = 0; j < 8; j++) {
        if ((crc & 0x8000) != 0) {
          crc = (crc << 1) ^ 0x1021;
        } else {
          crc <<= 1;
        }
      }
    }
    return (crc & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  @override
  Widget build(BuildContext context) {
    final String finalQRData = generatePromptPayPayload(_promptPayId, _amount);

    return Scaffold(
      appBar: AppBar(title: const Text("จ่ายเงิน 100.00 บาท")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: QrImageView(
                data: finalQRData,
                version: QrVersions.auto,
                size: 260.0,
              ),
            ),
            const SizedBox(height: 25),
            Text(
              "ยอดชำระ: ${_amount.toStringAsFixed(2)} บาท",
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "รหัส QR ชุดนี้คำนวณ CRC ใหม่แล้ว\nลองสแกนดูครับ!",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.blue),
            ),
          ],
        ),
      ),
    );
  }
}
