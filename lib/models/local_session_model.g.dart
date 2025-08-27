// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_session_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LocalSessionModelAdapter extends TypeAdapter<LocalSessionModel> {
  @override
  final int typeId = 3;

  @override
  LocalSessionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LocalSessionModel(
      sessionId: fields[0] as String,
      goalId: fields[1] as String,
      startTime: fields[2] as DateTime,
      endTime: fields[3] as DateTime?,
      durationMinutes: fields[4] as int,
      notes: fields[5] as String?,
      category: fields[6] as String,
    );
  }

  @override
  void write(BinaryWriter writer, LocalSessionModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.sessionId)
      ..writeByte(1)
      ..write(obj.goalId)
      ..writeByte(2)
      ..write(obj.startTime)
      ..writeByte(3)
      ..write(obj.endTime)
      ..writeByte(4)
      ..write(obj.durationMinutes)
      ..writeByte(5)
      ..write(obj.notes)
      ..writeByte(6)
      ..write(obj.category);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalSessionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
