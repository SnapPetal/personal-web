package biz.thonbecker.personal.debtcrush.platform.web;

public record DebtCrushLevelSaveRequest(int debtPaid, int stars, boolean won) {}
