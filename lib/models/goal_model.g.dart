// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'goal_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class GoalModelAdapter extends TypeAdapter<GoalModel> {
  @override
  final int typeId = 2;

  @override
  GoalModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return GoalModel(
      id: fields[0] as String,
      userId: fields[1] as String,
      title: fields[2] as String,
      description: fields[3] as String?,
      priority: fields[4] as GoalPriority,
      targetHours: fields[5] as double,
      timeframe: fields[6] as GoalTimeframe,
      category: fields[7] as String,
      deadline: fields[8] as DateTime?,
      isActive: fields[9] as bool,
      createdAt: fields[10] as DateTime,
      updatedAt: fields[11] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, GoalModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.priority)
      ..writeByte(5)
      ..write(obj.targetHours)
      ..writeByte(6)
      ..write(obj.timeframe)
      ..writeByte(7)
      ..write(obj.category)
      ..writeByte(8)
      ..write(obj.deadline)
      ..writeByte(9)
      ..write(obj.isActive)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoalModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class GoalPriorityAdapter extends TypeAdapter<GoalPriority> {
  @override
  final int typeId = 0;

  @override
  GoalPriority read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return GoalPriority.high;
      case 1:
        return GoalPriority.medium;
      case 2:
        return GoalPriority.low;
      default:
        return GoalPriority.high;
    }
  }

  @override
  void write(BinaryWriter writer, GoalPriority obj) {
    switch (obj) {
      case GoalPriority.high:
        writer.writeByte(0);
        break;
      case GoalPriority.medium:
        writer.writeByte(1);
        break;
      case GoalPriority.low:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoalPriorityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class GoalTimeframeAdapter extends TypeAdapter<GoalTimeframe> {
  @override
  final int typeId = 1;

  @override
  GoalTimeframe read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return GoalTimeframe.daily;
      case 1:
        return GoalTimeframe.weekly;
      case 2:
        return GoalTimeframe.total;
      default:
        return GoalTimeframe.daily;
    }
  }

  @override
  void write(BinaryWriter writer, GoalTimeframe obj) {
    switch (obj) {
      case GoalTimeframe.daily:
        writer.writeByte(0);
        break;
      case GoalTimeframe.weekly:
        writer.writeByte(1);
        break;
      case GoalTimeframe.total:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoalTimeframeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
