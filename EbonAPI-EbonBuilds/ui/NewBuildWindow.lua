local _, ns = ...

local L = ns.L

local WIDTH, HEIGHT = 360, 170
local BUTTON_HEIGHT = 22
local BUTTON_WIDTH = 86
local FIELD_WIDTH = 320
local NAME_LIMIT = 32

local NewBuildWindow = {}
ns.NewBuildWindow = NewBuildWindow

local window, root, edit, descBox, saveButton, deleteButton, messageLine
local editing, pending
local message = ""

local function setMessage(text)
    message = text or ""
    if messageLine then
        messageLine:Refresh()
    end
end

local function cancel()
    window:Close()
end

local function submit()
    local name = strtrim(edit:GetText() or "")
    if name == "" then
        setMessage(ns.K.RED .. L.NEWBUILD_EMPTY .. ns.K.R)
        edit:SetFocus()
        return
    end
    local description = descBox.edit:GetText() or ""
    local Builds = ns.Builds
    if editing then
        local saved = Builds.Save(editing.id, { title = name, comments = description })
        if saved then
            editing = saved
        end
        window:Close()
        return
    end
    local build = Builds.Create({
        title = name,
        comments = description,
        class = ns.Class(),
        spec = ns.Spec(),
        settings = Builds.DefaultSettings(),
    })
    if build then
        Builds.SetActive(build.id)
    end
    window:Close()
end

local function confirmDelete()
    if not editing then return end
    local target = editing
    ns.api:Dialog({
        text = string.format(L.DELETE_BUILD_CONFIRM, target.title or L.UNTITLED),
        acceptKey = "DELETE",
        cancelKey = "CANCEL",
        onAccept = function()
            ns.Builds.Delete(target.id)
            if editing and editing.id == target.id then
                window:Close()
            end
        end,
    })
end

local function applyMode()
    local target = pending
    pending = nil
    editing = target
    edit:SetText(target and target.title or "")
    descBox.edit:SetText(target and target.comments or "")
    setMessage("")
    if target then
        deleteButton:Show()
    else
        deleteButton:Hide()
    end
    if window.Refresh then
        window:Refresh()
    end
    saveButton:Refresh()
    edit:SetFocus()
end

local function titleText()
    if editing then return L.EDIT_BUILD_TITLE end
    return L.NEWBUILD_TITLE
end

local function hintText()
    return L.NEWBUILD_HINT
end

local function messageText()
    return message
end

local function saveText()
    if editing then return L.SAVE_BUILD end
    return L.NEWBUILD_CREATE
end

local function deleteText()
    return L.DELETE_BUILD
end

local function cancelText()
    return L.SHARE_CANCEL
end

local function onText()
    if message ~= "" then
        setMessage("")
    end
end

local function button(x, getter, onClick)
    local element = ns.api:Create("button", root, { width = BUTTON_WIDTH, text = getter, onClick = onClick })
    element:SetWidth(BUTTON_WIDTH)
    element:SetHeight(BUTTON_HEIGHT)
    element:SetPoint("TOPLEFT", root, "TOPLEFT", x, -(HEIGHT - 40))
    return element
end

local function build()
    local api = ns.api
    window = api:Window("newbuild", { text = titleText, width = WIDTH, height = HEIGHT })
    window:SetFrameStrata("DIALOG")

    root = CreateFrame("Frame", nil, window)
    root:SetWidth(WIDTH)
    root:SetHeight(HEIGHT)
    root:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
    root:SetFrameLevel(window:GetFrameLevel() + 5)

    local hint = api:Create("text", root, { width = FIELD_WIDTH, text = hintText })
    hint:SetPoint("TOPLEFT", root, "TOPLEFT", 20, -38)

    local input = api:Create("input", root, { width = FIELD_WIDTH })
    input:SetPoint("TOPLEFT", root, "TOPLEFT", 20, -54)
    edit = input.edit
    edit:SetMaxLetters(NAME_LIMIT)
    edit:SetScript("OnEnterPressed", submit)
    edit:SetScript("OnEscapePressed", cancel)
    edit:HookScript("OnTextChanged", onText)

    descBox = ns.Widgets.Field(root, { width = FIELD_WIDTH }, "FORM_DESCRIPTION_HINT")
    descBox:SetPoint("TOPLEFT", root, "TOPLEFT", 20, -82)

    messageLine = api:Create("text", root, { width = FIELD_WIDTH, text = messageText })
    messageLine:SetPoint("TOPLEFT", root, "TOPLEFT", 20, -110)

    saveButton = button(WIDTH - 20 - BUTTON_WIDTH - 10 - BUTTON_WIDTH, saveText, submit)
    deleteButton = button(20, deleteText, confirmDelete)
    deleteButton:Hide()
    button(WIDTH - 20 - BUTTON_WIDTH, cancelText, cancel)

    window:HookScript("OnShow", applyMode)
    return window
end

local function hide()
    if window then
        window:Close()
    end
end

function NewBuildWindow.Open(target)
    pending = target
    ns.Shell.OpenFloat("newbuild")
    if window and window:IsShown() and pending then
        applyMode()
    end
end

ns.Shell.RegisterFloat("newbuild", { build = build, hide = hide })
