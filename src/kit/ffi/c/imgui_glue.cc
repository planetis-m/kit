#include "3rd/hey_imgui.cc"

// What kit/ui needs of the inner types, whose layout is known only here.
extern "C" int kitWindowStackSize(void) { return ImGui::GetCurrentContext()->CurrentWindowStack.Size; }
extern "C" bool kitSkipItems(ImGuiWindow* window) { return window->SkipItems; }
extern "C" ImVec2* kitCursorPos(ImGuiWindow* window) { return &window->DC.CursorPos; }
extern "C" float kitTextBaseOffset(ImGuiWindow* window) { return window->DC.CurrLineTextBaseOffset; }
extern "C" ImRect* kitWorkRect(ImGuiWindow* window) { return &window->WorkRect; }
extern "C" ImRect* kitBgClipRect(ImGuiTable* table) { return &table->BgClipRect; }
extern "C" int kitColumnAt(ImGuiTable* table, int order) {
    return order < table->DisplayOrderToIndex.size() ? table->DisplayOrderToIndex[order] : -1;
}
