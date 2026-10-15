import '../../../quill_delta.dart';

/// 一次文档编辑的来源或类型，由操作入口识别并随实际变更传递。
///
/// 这里只标记操作语义，具体计分和抵消规则由应用层统计器决定。
enum EditOrigin {
  /// 光标处的普通输入，根据平台文本变化和选区识别，不能证明是真人逐键输入。
  input,

  /// 选中文字后通过键盘输入新内容，覆盖原选区。
  selectedInput,

  /// 键盘删除，包括退格、Delete 和选中内容后按删除键。
  delete,

  /// 剪切选中文字：将内容复制到剪贴板，并从文档中删除。
  cut,

  /// 粘贴内容，包括光标处插入、覆盖选区以及富文本粘贴。
  paste,

  /// AI 相关修改，包括预览、应用结果、取消预览和收尾整理。
  ai,

  /// 明确的替换命令，例如查找替换、全部替换和纠错替换。
  replace,

  /// 撤销历史操作，实际结果可能增加或减少正文，也可能只改变格式。
  undo,

  /// 重做历史操作，实际结果可能增加或减少正文，也可能只改变格式。
  redo,

  /// 明确由应用程序主动修改，例如恢复内容、重置正文或工具栏直接插入。
  programmatic,

  /// 输入法组字会话内的文本变化，是否确认由配套的组字生命周期事件决定。
  composingCandidate,

  /// 平台文本更新无法归为普通输入、选中输入或删除，例如某些自动纠错。
  /// 与 replace 不同，此时没有明确的应用替换命令来源。
  platformReplacement,

  /// 来源无法可靠确定，例如未传操作信息或平台文本与实际文档不一致。
  unknown
}

/// 一次同步编辑操作的不可变身份信息，通过参数显式传递。
class EditOperation {
  /// 创建归属于单个文档的操作，调用方应通过 Document.edit 获取。
  const EditOperation(this.id, this.origin, this.documentToken,
      {this.compositionId});
  final int id;
  final EditOrigin origin;
  final Object documentToken;
  final int? compositionId;
}

/// 按顺序传递的统计事件，与历史记录和常规界面变更通知分开。
abstract class DocumentEditEvent {
  /// 该事件发生后的文档修订号。
  int get revision;
}

/// 标记一次操作开始，即使该操作最终没有产生文档变化。
class EditStarted implements DocumentEditEvent {
  /// 保存不可变的操作身份信息，以及操作开始时的文档修订号。
  const EditStarted(this.operation, this.revision);
  final EditOperation operation;
  @override
  final int revision;
}

/// 同步变更事件全部发出后，标记本次操作结束。
class EditEnded implements DocumentEditEvent {
  /// 保存操作结束信息；失败操作中已执行的部分变更不得计为有效输入。
  const EditEnded(this.operation, this.revision, {required this.failed});
  final EditOperation operation;
  @override
  final int revision;
  final bool failed;
}

/// 在按事件顺序确定的结算或文档切换边界上，携带文档快照。
class EditCheckpoint implements DocumentEditEvent {
  /// 通过 token 将此边界事件关联到等待它的调用方。
  const EditCheckpoint(this.token, this.snapshot, this.revision);
  final Object token;
  final Delta snapshot;
  @override
  final int revision;
}

/// 输入法组字生命周期；即使正文没有变化，也需要发送阶段事件。
enum CompositionPhase { start, update, commit, cancel }

/// 携带组字快照，以及当前尚未确认文本的 UTF-16 偏移范围。
class EditComposition implements DocumentEditEvent {
  /// 保存组字状态更新，使其独立于常规文本变更通知传递。
  const EditComposition(
      this.id, this.phase, this.origin, this.snapshot, this.revision,
      {this.start, this.end});
  final int id;
  final CompositionPhase phase;
  final EditOrigin origin;
  final Delta snapshot;
  @override
  final int revision;
  final int? start;
  final int? end;
}
