local Services = {
    Players = game:GetService("Players"),
    RunService = game:GetService("RunService"),
    Workspace = game:GetService("Workspace"),
    ReplicatedStorage = game:GetService("ReplicatedStorage"),
    UserInputService = game:GetService("UserInputService"),
    CoreGui = game:GetService("CoreGui")
}

local LocalPlayer = Services.Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function GetUiParent()
    local parentGui = nil
    pcall(function()
        if gethui then
            parentGui = gethui()
        end
    end)
    if not parentGui then
        parentGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or Services.CoreGui
    end
    return parentGui
end

-- Bersihkan instance WindUI lama jika script di-execute ulang
pcall(function()
    local p = GetUiParent()
    if p then
        for _, child in ipairs(p:GetChildren()) do
            if child:IsA("ScreenGui") and (child.Name:lower():find("windui") or child.Name:lower():find("pegasus")) then
                child:Destroy()
            end
        end
    end
end)

local function LoadWindUI()
    local urls = {
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
    }
    for _, url in ipairs(urls) do
        local ok, src = pcall(function()
            return game:HttpGet(url, true)
        end)
        if not ok or type(src) ~= "string" or #src < 50 then
            ok, src = pcall(function()
                return game:HttpGet(url)
            end)
        end
        if ok and type(src) == "string" and #src > 50 then
            local fn, loadErr = loadstring(src)
            if fn then
                local runOk, lib = pcall(fn)
                if runOk and type(lib) == "table" then
                    return lib
                end
            else
                warn("[Pegasus Hub] Loadstring WindUI gagal: " .. tostring(loadErr))
            end
        end
    end
    return nil
end

local WindUI = LoadWindUI()
if not WindUI then
    warn("[Pegasus Hub] Gagal memuat WindUI dari sumber jarak jauh.")
    return
end

local MAX_BAG_COINS_V1 = 40
local FLING_BACK_DISTANCE = 1.9
local SKY_LIMIT_Y = math.huge
local VOID_LIMIT_Y = math.huge

local LanguageOptions = {
    "Indonesia",
    "English (Usa)",
    "English (Australian)",
    "English",
    "Germany",
    "Russia",
    "france",
    "Portugal",
    "japan",
    "China",
    "Taiwan",
    "Malaysia"
}

local Translations = {
    ["Indonesia"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Combat & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Bahasa",
        ToolsTab = "🛡️ Troll & Keamanan",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Maks 40)",
        AutoCoinsV1Desc = "Berhenti otomatis & kembali ke posisi awal saat mencapai 40 koin",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Mengumpulkan koin dengan Safe Spot",
        MethodV1Title = "🍬 Metode V1",
        ModeV1Title = "👻 Mode V1",
        RoleEspTitle = "👁️ ESP Peran",
        RoleEspDesc = "Menampilkan Murderer, Sheriff, dan Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Melacak posisi Gun Drop & label GUN DROP IS HERE",
        AutoTpGunTitle = "⚡ Auto Teleport Gun Drop (Jeda 1,1 Detik)",
        AutoTpGunDesc = "Otomatis mengambil gun yang jatuh lalu kembali",
        SilentAimTitle = "🎯 Silent Aim (Lintas Ruangan ke Badan Murderer)",
        SilentAimDesc = "Menampilkan tombol tembak Sheriff & mengarah ke badan Murderer",
        ShiftLockTitle = "🔒 Shift Lock Aim & Kunci Kamera",
        ShiftLockDesc = "Mengunci arah kamera ke HRP Murderer",
        EmoteSelectTitle = "🎭 Pilih Emote",
        EmoteLoopTitle = "🔁 Ulangi Emote",
        EmoteLoopDesc = "Memutar emote berulang hingga dihentikan",
        PlayEmoteBtn = "▶️ Mainkan Emote (FE)",
        StopEmoteBtn = "⏹️ Hentikan Emote",
        SelectLangTitle = "🌐 Pilih Bahasa",
        ApplyLangBtn = "✅ Terapkan Bahasa",
        FlingSpinTitle = "💥 Fling Spin (Tegak ~1,9 Studs di Belakang)",
        FlingSpinDesc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang target",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Memblokir kick/ban lokal, remote anti-cheat umum, & kecepatan tidak wajar",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Salin CFrame Karakter",
        CloseScriptBtn = "❌ Tutup & Hentikan Script",
        ShootBtnText = "🔫 TEMBAK MURDER",
        LangAppliedMsg = "Bahasa diubah menjadi: "
    },
    ["Malaysia"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Combat & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Bahasa",
        ToolsTab = "🛡️ Troll & Keselamatan",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Maks 40)",
        AutoCoinsV1Desc = "Berhenti automatik & kembali ke posisi asal apabila mencapai 40 syiling",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Mengumpul syiling menggunakan Safe Spot",
        MethodV1Title = "🍬 Kaedah V1",
        ModeV1Title = "👻 Mod V1",
        RoleEspTitle = "👁️ ESP Peranan",
        RoleEspDesc = "Menunjukkan Murderer, Sheriff, dan Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Mengesan kedudukan Gun Drop & label GUN DROP IS HERE",
        AutoTpGunTitle = "⚡ Auto Teleport Gun Drop (Jeda 1.1 Saat)",
        AutoTpGunDesc = "Mengambil senjata yang jatuh secara automatik lalu kembali",
        SilentAimTitle = "🎯 Silent Aim (Lintas Bilik ke Badan Murderer)",
        SilentAimDesc = "Memaparkan butang tembak Sheriff & menghala ke badan Murderer",
        ShiftLockTitle = "🔒 Shift Lock Aim & Kunci Kamera",
        ShiftLockDesc = "Mengunci kamera ke arah HRP Murderer",
        EmoteSelectTitle = "🎭 Pilih Emote",
        EmoteLoopTitle = "🔁 Ulang Emote",
        EmoteLoopDesc = "Mengulang emote secara berterusan sehingga dihentikan",
        PlayEmoteBtn = "▶️ Mainkan Emote (FE)",
        StopEmoteBtn = "⏹️ Hentikan Emote",
        SelectLangTitle = "🌐 Pilih Bahasa",
        ApplyLangBtn = "✅ Gunakan Bahasa",
        FlingSpinTitle = "💥 Fling Spin (Tegak ~1.9 Studs di Belakang)",
        FlingSpinDesc = "Kekal tegak lurus, berputar laju & ikut ~1.9 studs di belakang sasaran",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Kekal tegak lurus, berputar laju & ikut ~1.9 studs di belakang Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Kekal tegak lurus, berputar laju & ikut ~1.9 studs di belakang Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Menyekat kick/ban setempat, remote anti-cheat biasa, & halaju luar biasa",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Salin CFrame Aksara",
        CloseScriptBtn = "❌ Tutup & Hentikan Skrip",
        ShootBtnText = "🔫 TEMBAK MURDER",
        LangAppliedMsg = "Bahasa ditukar kepada: "
    },
    ["English (Usa)"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Combat & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Language",
        ToolsTab = "🛡️ Troll & Security",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Max 40)",
        AutoCoinsV1Desc = "Auto-stop & return to start spot at 40 coins",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Collect coins using Safe Spot",
        MethodV1Title = "🍬 Method V1",
        ModeV1Title = "👻 Mode V1",
        RoleEspTitle = "👁️ Role ESP",
        RoleEspDesc = "Show Murderer, Sheriff, and Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Track Gun Drop position & GUN DROP IS HERE tag",
        AutoTpGunTitle = "⚡ Auto Teleport Gun Drop (1.1s Delay)",
        AutoTpGunDesc = "Automatically grab dropped gun then return",
        SilentAimTitle = "🎯 Silent Aim (Cross-Room to Murderer Body)",
        SilentAimDesc = "Show Sheriff shoot button & aim at Murderer body",
        ShiftLockTitle = "🔒 Shift Lock Aim & Camera Lock",
        ShiftLockDesc = "Lock camera toward Murderer HRP",
        EmoteSelectTitle = "🎭 Select Emote",
        EmoteLoopTitle = "🔁 Loop Emote",
        EmoteLoopDesc = "Repeat emote continuously until stopped",
        PlayEmoteBtn = "▶️ Play Emote (FE)",
        StopEmoteBtn = "⏹️ Stop Emote",
        SelectLangTitle = "🌐 Select Language",
        ApplyLangBtn = "✅ Apply Language",
        FlingSpinTitle = "💥 Fling Spin (Upright ~1.9 Studs Behind)",
        FlingSpinDesc = "Stay upright, spin fast & follow ~1.9 studs behind target",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Stay upright, spin fast & follow ~1.9 studs behind Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Stay upright, spin fast & follow ~1.9 studs behind Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Block local kick/ban, common anti-cheat remotes, & abnormal velocity",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Copy Character CFrame",
        CloseScriptBtn = "❌ Close & Stop Script",
        ShootBtnText = "🔫 SHOOT MURDER",
        LangAppliedMsg = "Language set to: "
    },
    ["English (Australian)"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Combat & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Language",
        ToolsTab = "🛡️ Troll & Security",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Max 40)",
        AutoCoinsV1Desc = "Auto-stop & head back to start spot at 40 coins",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Collect coins using Safe Spot",
        MethodV1Title = "🍬 Method V1",
        ModeV1Title = "👻 Mode V1",
        RoleEspTitle = "👁️ Role ESP",
        RoleEspDesc = "Spot Murderer, Sheriff, and Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Track Gun Drop spot & GUN DROP IS HERE tag",
        AutoTpGunTitle = "⚡ Auto Teleport Gun Drop (1.1s Delay)",
        AutoTpGunDesc = "Auto-grab dropped gun then head back",
        SilentAimTitle = "🎯 Silent Aim (Cross-Room to Murderer Body)",
        SilentAimDesc = "Show Sheriff shoot button & aim at Murderer body",
        ShiftLockTitle = "🔒 Shift Lock Aim & Camera Lock",
        ShiftLockDesc = "Lock camera onto Murderer HRP",
        EmoteSelectTitle = "🎭 Select Emote",
        EmoteLoopTitle = "🔁 Loop Emote",
        EmoteLoopDesc = "Loop emote until stopped",
        PlayEmoteBtn = "▶️ Play Emote (FE)",
        StopEmoteBtn = "⏹️ Stop Emote",
        SelectLangTitle = "🌐 Select Language",
        ApplyLangBtn = "✅ Apply Language",
        FlingSpinTitle = "💥 Fling Spin (Upright ~1.9 Studs Behind)",
        FlingSpinDesc = "Stay upright, spin fast & follow ~1.9 studs behind target",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Stay upright, spin fast & follow ~1.9 studs behind Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Stay upright, spin fast & follow ~1.9 studs behind Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Block local kick/ban, common anti-cheat remotes, & dodgy velocity",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Copy Character CFrame",
        CloseScriptBtn = "❌ Close & Stop Script",
        ShootBtnText = "🔫 SHOOT MURDER",
        LangAppliedMsg = "Language set to: "
    },
    ["English"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Combat & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Language",
        ToolsTab = "🛡️ Troll & Security",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Max 40)",
        AutoCoinsV1Desc = "Auto-stop & return to start position at 40 coins",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Collect coins using Safe Spot",
        MethodV1Title = "🍬 Method V1",
        ModeV1Title = "👻 Mode V1",
        RoleEspTitle = "👁️ Role ESP",
        RoleEspDesc = "Highlight Murderer, Sheriff, and Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Track Gun Drop position & GUN DROP IS HERE tag",
        AutoTpGunTitle = "⚡ Auto Teleport Gun Drop (1.1s Delay)",
        AutoTpGunDesc = "Automatically pick up dropped gun then return",
        SilentAimTitle = "🎯 Silent Aim (Cross-Room to Murderer Body)",
        SilentAimDesc = "Show Sheriff shoot button & aim at Murderer body",
        ShiftLockTitle = "🔒 Shift Lock Aim & Camera Lock",
        ShiftLockDesc = "Lock camera toward Murderer HRP",
        EmoteSelectTitle = "🎭 Select Emote",
        EmoteLoopTitle = "🔁 Loop Emote",
        EmoteLoopDesc = "Loop emote continuously until stopped",
        PlayEmoteBtn = "▶️ Play Emote (FE)",
        StopEmoteBtn = "⏹️ Stop Emote",
        SelectLangTitle = "🌐 Select Language",
        ApplyLangBtn = "✅ Apply Language",
        FlingSpinTitle = "💥 Fling Spin (Upright ~1.9 Studs Behind)",
        FlingSpinDesc = "Stay upright, spin fast & follow ~1.9 studs behind target",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Stay upright, spin fast & follow ~1.9 studs behind Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Stay upright, spin fast & follow ~1.9 studs behind Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Block local kick/ban, common anti-cheat remotes, & abnormal velocity",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Copy Character CFrame",
        CloseScriptBtn = "❌ Close & Stop Script",
        ShootBtnText = "🔫 SHOOT MURDER",
        LangAppliedMsg = "Language changed to: "
    },
    ["Germany"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Kampf & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Sprache",
        ToolsTab = "🛡️ Troll & Sicherheit",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Max. 40)",
        AutoCoinsV1Desc = "Automatischer Stopp & Rückkehr zum Start bei 40 Coins",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Coins mit Safe Spot sammeln",
        MethodV1Title = "🍬 Methode V1",
        ModeV1Title = "👻 Modus V1",
        RoleEspTitle = "👁️ Rollen-ESP",
        RoleEspDesc = "Zeigt Murderer, Sheriff und Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Verfolgt Gun Drop & GUN DROP IS HERE Label",
        AutoTpGunTitle = "⚡ Auto Teleport Gun Drop (1,1s Pause)",
        AutoTpGunDesc = "Hebt fallengelassene Waffe auf & kehrt zurück",
        SilentAimTitle = "🎯 Silent Aim (Raumübergreifend auf Murderer)",
        SilentAimDesc = "Zeigt Sheriff-Schussbutton & zielt auf den Murderer",
        ShiftLockTitle = "🔒 Shift Lock Aim & Kamerasperre",
        ShiftLockDesc = "Sperrt die Kamera auf den Murderer-HRP",
        EmoteSelectTitle = "🎭 Emote Auswählen",
        EmoteLoopTitle = "🔁 Emote Wiederholen",
        EmoteLoopDesc = "Emote bis zum Stoppen wiederholen",
        PlayEmoteBtn = "▶️ Emote Abspielen (FE)",
        StopEmoteBtn = "⏹️ Emote Stoppen",
        SelectLangTitle = "🌐 Sprache Auswählen",
        ApplyLangBtn = "✅ Sprache Anwenden",
        FlingSpinTitle = "💥 Fling Spin (Aufrecht ~1,9 Studs Dahinter)",
        FlingSpinDesc = "Bleibt aufrecht, dreht schnell & folgt ~1,9 Studs hinter dem Ziel",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Bleibt aufrecht, dreht schnell & folgt ~1,9 Studs hinter dem Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Bleibt aufrecht, dreht schnell & folgt ~1,9 Studs hinter dem Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Blockiert lokalen Kick/Ban, Anti-Cheat-Remotes & anomale Geschwindigkeit",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Charakter-CFrame Kopieren",
        CloseScriptBtn = "❌ Skript Schließen & Stoppen",
        ShootBtnText = "🔫 MURDER TREFFEN",
        LangAppliedMsg = "Sprache geändert zu: "
    },
    ["Russia"] = {
        FarmTab = "🪙 Фарм и визуал",
        CombatTab = "🎯 Бой и аимбот",
        EmotesTab = "🎭 Эмоции (FE)",
        LanguageTab = "🌐 Язык",
        ToolsTab = "🛡️ Тролль и защита",
        AutoCoinsV1Title = "🪙 Автомонеты V1 (Макс. 40)",
        AutoCoinsV1Desc = "Автостоп и возврат на старт при 40 монетах",
        AutoCoinsV2Title = "💰 Автомонеты V2",
        AutoCoinsV2Desc = "Сбор монет через Safe Spot",
        MethodV1Title = "🍬 Метод V1",
        ModeV1Title = "👻 Режим V1",
        RoleEspTitle = "👁️ ESP ролей",
        RoleEspDesc = "Показывает Murderer, Sheriff и Innocent",
        GunDropEspTitle = "🔫 ESP выпавшего оружия",
        GunDropEspDesc = "Отслеживает выпавшее оружие и метку GUN DROP IS HERE",
        AutoTpGunTitle = "⚡ Автотелепорт к оружию (Пауза 1,1 с)",
        AutoTpGunDesc = "Автоматически подбирает оружие и возвращает назад",
        SilentAimTitle = "🎯 Silent Aim (Сквозь стены в тело Murderer)",
        SilentAimDesc = "Показывает кнопку выстрела Sheriff и целится в Murderer",
        ShiftLockTitle = "🔒 Shift Lock Aim и фиксация камеры",
        ShiftLockDesc = "Направляет камеру на HRP Murderer",
        EmoteSelectTitle = "🎭 Выбор эмоции",
        EmoteLoopTitle = "🔁 Зациклить эмоцию",
        EmoteLoopDesc = "Повторять эмоцию до остановки",
        PlayEmoteBtn = "▶️ Запустить эмоцию (FE)",
        StopEmoteBtn = "⏹️ Остановить эмоцию",
        SelectLangTitle = "🌐 Выбор языка",
        ApplyLangBtn = "✅ Применить язык",
        FlingSpinTitle = "💥 Fling Spin (Ровно ~1.9 studs сзади)",
        FlingSpinDesc = "Держит вертикально, быстро крутит и следует ~1.9 studs позади цели",
        AutoFlingSheriffTitle = "🔫 Авто-флинг Sheriff",
        AutoFlingSheriffDesc = "Держит вертикально, быстро крутит и следует ~1.9 studs позади Sheriff",
        AutoFlingMurderTitle = "🔪 Авто-флинг Murderer",
        AutoFlingMurderDesc = "Держит вертикально, быстро крутит и следует ~1.9 studs позади Murderer",
        AcBypassTitle = "🛡️ Обход античита",
        AcBypassDesc = "Блокирует локальный кик/бан, ремонты античита и скачки скорости",
        AntiFlingTitle = "🛡️ Анти-флинг",
        AntiSpinTitle = "🌀 Анти-спин",
        CopyCFrameBtn = "📋 Копировать CFrame",
        CloseScriptBtn = "❌ Закрыть и остановить скрипт",
        ShootBtnText = "🔫 ВЫСТРЕЛ В MURDER",
        LangAppliedMsg = "Язык изменён на: "
    },
    ["france"] = {
        FarmTab = "🪙 Farm & Visuel",
        CombatTab = "🎯 Combat & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Langue",
        ToolsTab = "🛡️ Troll & Sécurité",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Max 40)",
        AutoCoinsV1Desc = "Arrêt auto & retour au départ à 40 coins",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Récolter les coins avec Safe Spot",
        MethodV1Title = "🍬 Méthode V1",
        ModeV1Title = "👻 Mode V1",
        RoleEspTitle = "👁️ ESP Rôles",
        RoleEspDesc = "Affiche Murderer, Sheriff et Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Suit la position de l'arme & le tag GUN DROP IS HERE",
        AutoTpGunTitle = "⚡ Téléportation Auto Arme (Pause 1,1s)",
        AutoTpGunDesc = "Ramasse automatiquement l'arme tombée puis revient",
        SilentAimTitle = "🎯 Silent Aim (À travers les pièces sur Murderer)",
        SilentAimDesc = "Affiche le bouton de tir Sheriff & vise le corps du Murderer",
        ShiftLockTitle = "🔒 Shift Lock Aim & Verrouillage Caméra",
        ShiftLockDesc = "Verrouille la caméra vers le HRP du Murderer",
        EmoteSelectTitle = "🎭 Choisir une Emote",
        EmoteLoopTitle = "🔁 Boucler l'Emote",
        EmoteLoopDesc = "Répète l'emote en boucle jusqu'à l'arrêt",
        PlayEmoteBtn = "▶️ Lancer l'Emote (FE)",
        StopEmoteBtn = "⏹️ Arrêter l'Emote",
        SelectLangTitle = "🌐 Choisir la Langue",
        ApplyLangBtn = "✅ Appliquer la Langue",
        FlingSpinTitle = "💥 Fling Spin (Droit ~1,9 Studs Derrière)",
        FlingSpinDesc = "Reste droit, tourne vite & suit à ~1,9 studs derrière la cible",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Reste droit, tourne vite & suit à ~1,9 studs derrière le Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Reste droit, tourne vite & suit à ~1,9 studs derrière le Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Bloque kick/ban local, remotes anti-cheat courants & vitesse anormale",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Copier le CFrame",
        CloseScriptBtn = "❌ Fermer & Arrêter le Script",
        ShootBtnText = "🔫 TIRER MURDER",
        LangAppliedMsg = "Langue changée en : "
    },
    ["Portugal"] = {
        FarmTab = "🪙 Farm & Visual",
        CombatTab = "🎯 Combate & Aimbot",
        EmotesTab = "🎭 Emotes (FE)",
        LanguageTab = "🌐 Idioma",
        ToolsTab = "🛡️ Troll & Segurança",
        AutoCoinsV1Title = "🪙 Auto Coins V1 (Máx. 40)",
        AutoCoinsV1Desc = "Parar auto & voltar ao início com 40 moedas",
        AutoCoinsV2Title = "💰 Auto Coins V2",
        AutoCoinsV2Desc = "Coletar moedas usando Safe Spot",
        MethodV1Title = "🍬 Método V1",
        ModeV1Title = "👻 Modo V1",
        RoleEspTitle = "👁️ ESP de Funções",
        RoleEspDesc = "Mostrar Murderer, Sheriff e Innocent",
        GunDropEspTitle = "🔫 ESP Gun Drop",
        GunDropEspDesc = "Rastrear posição da arma & tag GUN DROP IS HERE",
        AutoTpGunTitle = "⚡ Teleporte Auto Gun Drop (Pausa 1,1s)",
        AutoTpGunDesc = "Pega a arma caída automaticamente e volta",
        SilentAimTitle = "🎯 Silent Aim (Entre Salas no Corpo do Murderer)",
        SilentAimDesc = "Exibe botão de tiro do Sheriff & mira no corpo do Murderer",
        ShiftLockTitle = "🔒 Shift Lock Aim & Trava de Câmera",
        ShiftLockDesc = "Trava a câmera no HRP do Murderer",
        EmoteSelectTitle = "🎭 Selecionar Emote",
        EmoteLoopTitle = "🔁 Repetir Emote",
        EmoteLoopDesc = "Repetir emote continuamente até parar",
        PlayEmoteBtn = "▶️ Tocar Emote (FE)",
        StopEmoteBtn = "⏹️ Parar Emote",
        SelectLangTitle = "🌐 Selecionar Idioma",
        ApplyLangBtn = "✅ Aplicar Idioma",
        FlingSpinTitle = "💥 Fling Spin (Reto ~1,9 Studs Atrás)",
        FlingSpinDesc = "Fica reto, gira rápido & segue ~1,9 studs atrás do alvo",
        AutoFlingSheriffTitle = "🔫 Auto Fling Sheriff",
        AutoFlingSheriffDesc = "Fica reto, gira rápido & segue ~1,9 studs atrás do Sheriff",
        AutoFlingMurderTitle = "🔪 Auto Fling Murderer",
        AutoFlingMurderDesc = "Fica reto, gira rápido & segue ~1,9 studs atrás do Murderer",
        AcBypassTitle = "🛡️ Anti-Cheat Bypasser",
        AcBypassDesc = "Bloqueia kick/ban local, remotes anti-cheat comuns & velocidade anômala",
        AntiFlingTitle = "🛡️ Anti Fling",
        AntiSpinTitle = "🌀 Anti Spin",
        CopyCFrameBtn = "📋 Copiar CFrame",
        CloseScriptBtn = "❌ Fechar & Parar Script",
        ShootBtnText = "🔫 ATIRAR MURDER",
        LangAppliedMsg = "Idioma alterado para: "
    },
    ["japan"] = {
        FarmTab = "🪙 ファーム＆ビジュアル",
        CombatTab = "🎯 コンバット＆エイム",
        EmotesTab = "🎭 エモート (FE)",
        LanguageTab = "🌐 言語",
        ToolsTab = "🛡️ トロール＆セキュリティ",
        AutoCoinsV1Title = "🪙 オートコイン V1 (最大40)",
        AutoCoinsV1Desc = "40コインで自動停止＆開始位置へ戻る",
        AutoCoinsV2Title = "💰 オートコイン V2",
        AutoCoinsV2Desc = "Safe Spotを使ってコインを収集",
        MethodV1Title = "🍬 方法 V1",
        ModeV1Title = "👻 モード V1",
        RoleEspTitle = "👁️ ロール ESP",
        RoleEspDesc = "Murderer・Sheriff・Innocentを表示",
        GunDropEspTitle = "🔫 ガンロップ ESP",
        GunDropEspDesc = "ドロップ銃の位置とGUN DROP IS HERE表示",
        AutoTpGunTitle = "⚡ 自動テレポート銃回収 (1.1秒待機)",
        AutoTpGunDesc = "落ちた銃を自動回収して元の場所へ戻る",
        SilentAimTitle = "🎯 サイレントエイム (部屋越しにMurdererの体へ)",
        SilentAimDesc = "Sheriff発射ボタンを表示しMurdererの体へエイム",
        ShiftLockTitle = "🔒 シフトロックエイム＆カメラ固定",
        ShiftLockDesc = "カメラをMurdererのHRPに向ける",
        EmoteSelectTitle = "🎭 エモート選択",
        EmoteLoopTitle = "🔁 エモートループ",
        EmoteLoopDesc = "停止するまでエモートを繰り返す",
        PlayEmoteBtn = "▶️ エモート再生 (FE)",
        StopEmoteBtn = "⏹️ エモート停止",
        SelectLangTitle = "🌐 言語を選択",
        ApplyLangBtn = "✅ 言語を適用",
        FlingSpinTitle = "💥 フリングスピン (直立・後方約1.9 studs)",
        FlingSpinDesc = "直立のまま高速回転しターゲットの約1.9 studs後ろを追従",
        AutoFlingSheriffTitle = "🔫 自動フリング Sheriff",
        AutoFlingSheriffDesc = "直立のまま高速回転しSheriffの約1.9 studs後ろを追従",
        AutoFlingMurderTitle = "🔪 自動フリング Murderer",
        AutoFlingMurderDesc = "直立のまま高速回転しMurdererの約1.9 studs後ろを追従",
        AcBypassTitle = "🛡️ アンチチートバイパス",
        AcBypassDesc = "ローカルKick/Ban・一般的なACリモート・異常速度をブロック",
        AntiFlingTitle = "🛡️ アンチフリング",
        AntiSpinTitle = "🌀 アンチスピン",
        CopyCFrameBtn = "📋 キャラのCFrameをコピー",
        CloseScriptBtn = "❌ スクリプトを終了",
        ShootBtnText = "🔫 MURDERを撃つ",
        LangAppliedMsg = "言語を変更しました: "
    },
    ["China"] = {
        FarmTab = "🪙 刷币与视觉",
        CombatTab = "🎯 战斗与自瞄",
        EmotesTab = "🎭 动作 (FE)",
        LanguageTab = "🌐 语言",
        ToolsTab = "🛡️ 整蛊与安全",
        AutoCoinsV1Title = "🪙 自动刷币 V1 (上限40)",
        AutoCoinsV1Desc = "达到40硬币后自动停止并返回起点",
        AutoCoinsV2Title = "💰 自动刷币 V2",
        AutoCoinsV2Desc = "结合 Safe Spot 自动收集硬币",
        MethodV1Title = "🍬 方式 V1",
        ModeV1Title = "👻 模式 V1",
        RoleEspTitle = "👁️ 身份透视 ESP",
        RoleEspDesc = "显示 Murderer、Sheriff 与 Innocent",
        GunDropEspTitle = "🔫 掉落枪械 ESP",
        GunDropEspDesc = "追踪掉落枪械位置与 GUN DROP IS HERE 标签",
        AutoTpGunTitle = "⚡ 自动传送捡枪 (间隔1.1秒)",
        AutoTpGunDesc = "自动传送拾取掉落枪械后返回",
        SilentAimTitle = "🎯 静默自瞄 (跨房间瞄准 Murderer 身体)",
        SilentAimDesc = "显示 Sheriff 开枪按钮并将瞄准投影至 Murderer 身体",
        ShiftLockTitle = "🔒 Shift Lock 自瞄与锁定视角",
        ShiftLockDesc = "将视角锁定朝向 Murderer 的 HRP",
        EmoteSelectTitle = "🎭 选择动作",
        EmoteLoopTitle = "🔁 循环动作",
        EmoteLoopDesc = "持续循环播放动作直到停止",
        PlayEmoteBtn = "▶️ 播放动作 (FE)",
        StopEmoteBtn = "⏹️ 停止动作",
        SelectLangTitle = "🌐 选择语言",
        ApplyLangBtn = "✅ 应用语言",
        FlingSpinTitle = "💥 甩飞旋转 (直立·目标后方约1.9 studs)",
        FlingSpinDesc = "保持直立、快速旋转并跟随目标后方约1.9 studs",
        AutoFlingSheriffTitle = "🔫 自动甩飞 Sheriff",
        AutoFlingSheriffDesc = "保持直立、快速旋转并跟随 Sheriff 后方约1.9 studs",
        AutoFlingMurderTitle = "🔪 自动甩飞 Murderer",
        AutoFlingMurderDesc = "保持直立、快速旋转并跟随 Murderer 后方约1.9 studs",
        AcBypassTitle = "🛡️ 反作弊绕过",
        AcBypassDesc = "阻止本地踢出/封禁、常见反作弊远程与异常速度",
        AntiFlingTitle = "🛡️ 防甩飞",
        AntiSpinTitle = "🌀 防旋转",
        CopyCFrameBtn = "📋 复制角色 CFrame",
        CloseScriptBtn = "❌ 关闭并停止脚本",
        ShootBtnText = "🔫 射击 MURDER",
        LangAppliedMsg = "语言已切换为: "
    },
    ["Taiwan"] = {
        FarmTab = "🪙 刷幣與視覺",
        CombatTab = "🎯 戰鬥與自瞄",
        EmotesTab = "🎭 動作 (FE)",
        LanguageTab = "🌐 語言",
        ToolsTab = "🛡️ 整蠱與安全",
        AutoCoinsV1Title = "🪙 自動刷幣 V1 (上限40)",
        AutoCoinsV1Desc = "達到40硬幣後自動停止並返回起點",
        AutoCoinsV2Title = "💰 自動刷幣 V2",
        AutoCoinsV2Desc = "搭配 Safe Spot 自動收集硬幣",
        MethodV1Title = "🍬 方式 V1",
        ModeV1Title = "👻 模式 V1",
        RoleEspTitle = "👁️ 身分透視 ESP",
        RoleEspDesc = "顯示 Murderer、Sheriff 與 Innocent",
        GunDropEspTitle = "🔫 掉落槍械 ESP",
        GunDropEspDesc = "追蹤掉落槍械位置與 GUN DROP IS HERE 標籤",
        AutoTpGunTitle = "⚡ 自動傳送撿槍 (間隔1.1秒)",
        AutoTpGunDesc = "自動傳送拾取掉落槍械後返回",
        SilentAimTitle = "🎯 靜默自瞄 (跨房間瞄準 Murderer 身體)",
        SilentAimDesc = "顯示 Sheriff 開槍按鈕並將瞄準投影至 Murderer 身體",
        ShiftLockTitle = "🔒 Shift Lock 自瞄與鎖定視角",
        ShiftLockDesc = "將視角鎖定朝向 Murderer 的 HRP",
        EmoteSelectTitle = "🎭 選擇動作",
        EmoteLoopTitle = "🔁 循環動作",
        EmoteLoopDesc = "持續循環播放動作直到停止",
        PlayEmoteBtn = "▶️ 播放動作 (FE)",
        StopEmoteBtn = "⏹️ 停止動作",
        SelectLangTitle = "🌐 選擇語言",
        ApplyLangBtn = "✅ 套用語言",
        FlingSpinTitle = "💥 甩飛旋轉 (直立·目標後方約1.9 studs)",
        FlingSpinDesc = "保持直立、快速旋轉並跟隨目標後方約1.9 studs",
        AutoFlingSheriffTitle = "🔫 自動甩飛 Sheriff",
        AutoFlingSheriffDesc = "保持直立、快速旋轉並跟隨 Sheriff 後方約1.9 studs",
        AutoFlingMurderTitle = "🔪 自動甩飛 Murderer",
        AutoFlingMurderDesc = "保持直立、快速旋轉並跟隨 Murderer 後方約1.9 studs",
        AcBypassTitle = "🛡️ 反作弊繞過",
        AcBypassDesc = "阻止本地踢出/封鎖、常見反作弊遠端與異常速度",
        AntiFlingTitle = "🛡️ 防甩飛",
        AntiSpinTitle = "🌀 防旋轉",
        CopyCFrameBtn = "📋 複製角色 CFrame",
        CloseScriptBtn = "❌ 關閉並停止腳本",
        ShootBtnText = "🔫 射擊 MURDER",
        LangAppliedMsg = "語言已切換為: "
    }
}

local function GetLangPack(langName)
    return Translations[langName] or Translations["Indonesia"]
end

local State = {
    AutoCoinsV1 = false,
    AutoCoinsV2 = false,
    FarmMethod = "Tween",
    FarmMode = "Normal",
    TweenSpeed = 22,
    CollectDelayV2 = 1.7,
    WaitDelayV2 = 1.5,
    MyCollectedCount = 0,
    ESPEnabled = false,
    GunDropESPEnabled = false,
    AutoTeleportGunDrop = false,
    AntiCheatBypass = true,
    SilentAimEnabled = false,
    ShiftLockAimEnabled = false,
    FlingSpinEnabled = false,
    AutoFlingSheriff = false,
    AutoFlingMurderer = false,
    AutoKillSheriff = false,
    AutoKillInnocent = false,
    AntiFlingEnabled = false,
    AntiSpinEnabled = false,
    SelectedEmote = "Wave",
    EmoteLoopEnabled = true,
    SelectedLanguage = "Indonesia",
    TargetPlayerName = "",
    ScriptRunning = true
}

local collectedCoins = {}
local SAFE_SPOT = CFrame.new(547.0, 461.2, 37.4)
local matchStartCFrame = nil
local lockedCameraCFrame = nil
local isCameraLocked = false
local activeEmoteTrack = nil
local flingSpinAngle = 0
local UiRefs = { Tabs = {}, Elements = {} }

local function SetElementText(elem, titleText, descText)
    if not elem then return end
    if titleText then
        pcall(function() if elem.SetTitle then elem:SetTitle(titleText) end end)
        pcall(function() if elem.Update then elem:Update({ Title = titleText, Desc = descText }) end end)
        pcall(function() elem.Title = titleText end)
    end
    if descText then
        pcall(function() if elem.SetDesc then elem:SetDesc(descText) end end)
        pcall(function() elem.Desc = descText end)
    end
end

local function NotifyHub(titleText, contentText)
    pcall(function()
        if WindUI and WindUI.Notify then
            WindUI:Notify({
                Title = titleText or "Pegasus Hub",
                Content = contentText or "",
                Duration = 3
            })
        end
    end)
end

local function CaptureMatchStartCFrame()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        matchStartCFrame = hrp.CFrame
    end
end

local function ResetCharacterPhysics()
    local char = LocalPlayer.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hrp then
            hrp.Anchored = false
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            local currentPos = hrp.Position
            local yawOnly = select(2, hrp.CFrame:ToEulerAnglesYXZ())
            hrp.CFrame = CFrame.new(currentPos) * CFrame.Angles(0, yawOnly, 0)
        end
        if hum then
            hum.PlatformStand = false
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end
end

local function TeleportBackToMatchStart()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hrp and matchStartCFrame then
        if hum then hum.PlatformStand = false end
        hrp.Anchored = false
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = matchStartCFrame
    end
end

local EmotePresets = {
    ["Wave"] = "rbxassetid://507770239",
    ["Cheer"] = "rbxassetid://507770677",
    ["Laugh"] = "rbxassetid://507770818",
    ["Dance 1"] = "rbxassetid://507771019",
    ["Dance 2"] = "rbxassetid://507776939",
    ["Dance 3"] = "rbxassetid://507777268",
    ["Point"] = "rbxassetid://507770453",
    ["Stadium"] = "rbxassetid://3360686498"
}

local function StopCurrentEmote()
    if activeEmoteTrack then
        pcall(function()
            activeEmoteTrack:Stop()
            activeEmoteTrack:Destroy()
        end)
        activeEmoteTrack = nil
    end
end

local function PlayFeEmote(emoteName, looped)
    StopCurrentEmote()
    local animId = EmotePresets[emoteName]
    if not animId then return false end

    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end

    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end

    local ok = pcall(function()
        local anim = Instance.new("Animation")
        anim.AnimationId = animId
        local track = animator:LoadAnimation(anim)
        track.Priority = Enum.AnimationPriority.Action
        track.Looped = (looped ~= false)
        track:Play(0.15)
        activeEmoteTrack = track
    end)

    return ok
end

LocalPlayer.CharacterAdded:Connect(function(newChar)
    collectedCoins = {}
    State.MyCollectedCount = 0
    activeEmoteTrack = nil
    isCameraLocked = false
    Camera.CameraType = Enum.CameraType.Custom
    task.spawn(function()
        local hrp = newChar:WaitForChild("HumanoidRootPart", 5)
        if hrp then
            task.wait(0.2)
            matchStartCFrame = hrp.CFrame
        end
    end)
end)

if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
    CaptureMatchStartCFrame()
end

local function LockCamera()
    if not isCameraLocked then
        isCameraLocked = true
        lockedCameraCFrame = Camera.CFrame
        Camera.CameraType = Enum.CameraType.Scriptable
    end
end

local function UnlockCamera()
    if isCameraLocked then
        isCameraLocked = false
        Camera.CameraType = Enum.CameraType.Custom
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            Camera.CameraSubject = hum
        end
    end
end

Services.RunService.RenderStepped:Connect(function()
    if isCameraLocked and lockedCameraCFrame then
        Camera.CFrame = lockedCameraCFrame
    end
end)

-- ==========================================
-- GUI KECIL FPS COUNTER (MOBILE / DRAGGABLE)
-- ==========================================
local FpsGui = nil
local function CreateSmallFpsGui()
    local parentGui = GetUiParent()
    if not parentGui then return nil end

    local oldGui = parentGui:FindFirstChild("PegasusSmallFpsGui")
    if oldGui then oldGui:Destroy() end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "PegasusSmallFpsGui"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = parentGui

    local frame = Instance.new("Frame")
    frame.Name = "FpsBox"
    frame.Size = UDim2.fromOffset(102, 32)
    frame.Position = UDim2.new(0.02, 0, 0.14, 0)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    frame.BackgroundTransparency = 0.15
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 210, 255)
    stroke.Thickness = 1.2
    stroke.Transparency = 0.25
    stroke.Parent = frame

    local label = Instance.new("TextLabel")
    label.Name = "FpsText"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "FPS: --"
    label.TextColor3 = Color3.fromRGB(0, 255, 140)
    label.TextSize = 14
    label.Font = Enum.Font.GothamBold
    label.Parent = frame

    local frames = 0
    local elapsed = 0
    local fpsConn = Services.RunService.RenderStepped:Connect(function(dt)
        if not State.ScriptRunning or not screenGui.Parent then return end
        frames += 1
        elapsed += dt
        if elapsed >= 0.5 then
            local currentFps = math.floor((frames / elapsed) + 0.5)
            label.Text = "FPS: " .. tostring(currentFps)
            if currentFps >= 50 then
                label.TextColor3 = Color3.fromRGB(0, 255, 140)
                stroke.Color = Color3.fromRGB(0, 255, 140)
            elseif currentFps >= 30 then
                label.TextColor3 = Color3.fromRGB(255, 210, 50)
                stroke.Color = Color3.fromRGB(255, 210, 50)
            else
                label.TextColor3 = Color3.fromRGB(255, 75, 75)
                stroke.Color = Color3.fromRGB(255, 75, 75)
            end
            frames = 0
            elapsed = 0
        end
    end)

    screenGui.Destroying:Connect(function()
        if fpsConn then fpsConn:Disconnect() end
    end)

    return screenGui
end

FpsGui = CreateSmallFpsGui()

local function GetPlayerRole(targetPlr)
    local success, role = pcall(function()
        local c = targetPlr.Character
        local b = targetPlr.Backpack
        local function scanContainer(cont)
            if not cont then return nil end
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local name = item.Name:lower()
                    if name:find("knife") or name:find("dagger") then
                        return "Murderer"
                    elseif name:find("gun") or name:find("revolver") then
                        return "Sheriff"
                    end
                end
            end
            return nil
        end
        return scanContainer(c) or scanContainer(b) or "Innocent"
    end)
    return success and role or "Innocent"
end

local function IsTargetInSkyOrVoid(tHrp, _tHum)
    if not tHrp then return true end
    local posY = tHrp.Position.Y
    if posY ~= posY or math.abs(posY) == math.huge then
        return true
    end
    if SKY_LIMIT_Y ~= math.huge and posY > SKY_LIMIT_Y then
        return true
    end
    if VOID_LIMIT_Y ~= math.huge and posY < VOID_LIMIT_Y then
        return true
    end
    return false
end

local function GetMurdererTarget()
    for _, plr in ipairs(Services.Players:GetPlayers()) do
        if plr ~= LocalPlayer and GetPlayerRole(plr) == "Murderer" then
            local tChar = plr.Character
            local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tHrp and tHum and tHum.Health > 0 then
                return plr, tChar, tHrp, tHum
            end
        end
    end
    return nil, nil, nil, nil
end

local function GetTargetByRole(desiredRole)
    for _, plr in ipairs(Services.Players:GetPlayers()) do
        if plr ~= LocalPlayer and GetPlayerRole(plr) == desiredRole then
            local tChar = plr.Character
            local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tHrp and tHum and tHum.Health > 0 then
                return plr, tChar, tHrp, tHum
            end
        end
    end
    return nil, nil, nil, nil
end

local function GetNearestPlayerTarget()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return nil, nil, nil, nil end

    local bestPlr, bestChar, bestHrp, bestHum = nil, nil, nil, nil
    local shortest = math.huge

    for _, plr in ipairs(Services.Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
            if tHrp and tHum and tHum.Health > 0 then
                local dist = (myHrp.Position - tHrp.Position).Magnitude
                if dist < shortest then
                    shortest = dist
                    bestPlr, bestChar, bestHrp, bestHum = plr, plr.Character, tHrp, tHum
                end
            end
        end
    end
    return bestPlr, bestChar, bestHrp, bestHum
end

local function FlingAtTarget(tHrp, tHum)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum and tHrp and tHrp.Parent) then
        ResetCharacterPhysics()
        return
    end

    if IsTargetInSkyOrVoid(tHrp, tHum) then
        ResetCharacterPhysics()
        return
    end

    hrp.Anchored = false
    hum.PlatformStand = false
    pcall(function()
        if hum:GetState() == Enum.HumanoidStateType.Physics or hum:GetState() == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end)

    local lookFlat = Vector3.new(tHrp.CFrame.LookVector.X, 0, tHrp.CFrame.LookVector.Z)
    if lookFlat.Magnitude < 0.01 then
        lookFlat = Vector3.new(0, 0, -1)
    else
        lookFlat = lookFlat.Unit
    end

    local targetVel = tHrp.AssemblyLinearVelocity
    local backPos = tHrp.Position - (lookFlat * FLING_BACK_DISTANCE) + (Vector3.new(targetVel.X, 0, targetVel.Z) * 0.04)

    flingSpinAngle = (flingSpinAngle + 85) % 360
    hrp.CFrame = CFrame.new(backPos) * CFrame.Angles(0, math.rad(flingSpinAngle), 0)
    hrp.AssemblyAngularVelocity = Vector3.new(0, 14000, 0)
    hrp.AssemblyLinearVelocity = (Vector3.new(targetVel.X, 0, targetVel.Z) * 1.4) + (lookFlat * 55) + Vector3.new(0, 75, 0)
end

local function IsAnyFlingActive()
    return State.FlingSpinEnabled or State.AutoFlingSheriff or State.AutoFlingMurderer
end

local function GetSheriffGun()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local function findGunIn(cont)
        if not cont then return nil end
        for _, item in ipairs(cont:GetChildren()) do
            if item:IsA("Tool") then
                local n = item.Name:lower()
                if n:find("gun") or n:find("revolver") then
                    return item
                end
            end
        end
        return nil
    end
    return findGunIn(char) or findGunIn(backpack)
end

local function IsHoldingGun()
    local char = LocalPlayer.Character
    if not char then return false end
    for _, item in ipairs(char:GetChildren()) do
        if item:IsA("Tool") then
            local n = item.Name:lower()
            if n:find("gun") or n:find("revolver") then
                return true
            end
        end
    end
    return false
end

local function ShootGunAtMurderer()
    if not State.ScriptRunning then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local gun = GetSheriffGun()

    if char and hum and hum.Health > 0 and gun then
        if gun.Parent ~= char then
            pcall(function()
                hum:EquipTool(gun)
            end)
            task.wait(0.05)
        end
        if gun:IsA("Tool") then
            pcall(function()
                gun:Activate()
            end)
        end
    end
end

-- ==========================================
-- GUI KECIL TOMBOL TEMBAK GUN (SILENT AIM / SHERIFF)
-- ==========================================
local ShootGui = nil
local ShootButtonFrame = nil
local ShootButtonLabel = nil

local function CreateSmallShootGui()
    local parentGui = GetUiParent()
    if not parentGui then return nil end

    local oldGui = parentGui:FindFirstChild("PegasusSilentAimShootGui")
    if oldGui then oldGui:Destroy() end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "PegasusSilentAimShootGui"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = parentGui

    local frame = Instance.new("Frame")
    frame.Name = "ShootBox"
    frame.Size = UDim2.fromOffset(148, 38)
    frame.Position = UDim2.new(0.70, 0, 0.65, 0)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Visible = false
    frame.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = frame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 70, 70)
    stroke.Thickness = 1.4
    stroke.Transparency = 0.2
    stroke.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Name = "ShootBtn"
    btn.Size = UDim2.fromScale(1, 1)
    btn.BackgroundTransparency = 1
    btn.Text = GetLangPack(State.SelectedLanguage).ShootBtnText
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 13
    btn.Font = Enum.Font.GothamBold
    btn.Parent = frame

    btn.MouseButton1Click:Connect(function()
        ShootGunAtMurderer()
    end)

    ShootButtonFrame = frame
    ShootButtonLabel = btn
    return screenGui
end

ShootGui = CreateSmallShootGui()

Services.RunService.Heartbeat:Connect(function()
    if not State.ScriptRunning or not ShootButtonFrame then return end
    local showBtn = State.SilentAimEnabled and (GetPlayerRole(LocalPlayer) == "Sheriff")
    ShootButtonFrame.Visible = showBtn
end)

-- ==========================================
-- HELPER ESP GUN DROP + NAMETAG "GUN DROP IS HERE"
-- ==========================================
local function GetGunDropAdornee(obj)
    if obj:IsA("BasePart") then
        return obj
    elseif obj:IsA("Model") then
        if obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then
            return obj.PrimaryPart
        end
        for _, child in ipairs(obj:GetDescendants()) do
            if child:IsA("BasePart") then
                return child
            end
        end
    end
    return nil
end

local function ClearGunDropESP()
    for _, obj in ipairs(Services.Workspace:GetDescendants()) do
        local hl = obj:FindFirstChild("CrypaxGunESP")
        if hl then hl:Destroy() end
        local tag = obj:FindFirstChild("CrypaxGunTag")
        if tag then tag:Destroy() end
    end
end

local function ApplyGunDropESP(obj)
    local adornee = GetGunDropAdornee(obj)
    if not adornee then return end

    if not obj:FindFirstChild("CrypaxGunESP") then
        local hl = Instance.new("Highlight")
        hl.Name = "CrypaxGunESP"
        hl.Adornee = obj
        hl.Parent = obj
        hl.FillColor = Color3.fromRGB(0, 150, 255)
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.FillTransparency = 0.3
        hl.OutlineTransparency = 0
    end

    if not obj:FindFirstChild("CrypaxGunTag") then
        local bill = Instance.new("BillboardGui")
        bill.Name = "CrypaxGunTag"
        bill.Adornee = adornee
        bill.Parent = obj
        bill.Size = UDim2.fromOffset(180, 34)
        bill.StudsOffset = Vector3.new(0, 2.5, 0)
        bill.AlwaysOnTop = true
        bill.MaxDistance = math.huge

        local txt = Instance.new("TextLabel")
        txt.Name = "Label"
        txt.Size = UDim2.fromScale(1, 1)
        txt.BackgroundColor3 = Color3.fromRGB(15, 20, 32)
        txt.BackgroundTransparency = 0.25
        txt.BorderSizePixel = 0
        txt.Text = "GUN DROP IS HERE"
        txt.TextColor3 = Color3.fromRGB(0, 220, 255)
        txt.TextStrokeTransparency = 0.2
        txt.TextSize = 14
        txt.Font = Enum.Font.GothamBold
        txt.Parent = bill

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = txt
    end
end

-- Anti-Cheat Bypasser + Proyeksi arah tembakan lintas ruangan ke badan Murderer tanpa menghalangi tembakan
task.spawn(function()
    pcall(function()
        if hookfunction and LocalPlayer and LocalPlayer.Kick then
            hookfunction(LocalPlayer.Kick, function(...)
                if State.AntiCheatBypass and State.ScriptRunning then
                    return nil
                end
                return ...
            end)
        end
    end)

    pcall(function()
        if getrawmetatable and setreadonly and newcclosure and getnamecallmethod then
            local mt = getrawmetatable(game)
            setreadonly(mt, false)
            local oldNamecall = mt.__namecall
            mt.__namecall = newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if State.ScriptRunning and typeof(method) == "string" then
                    local lowerMethod = method:lower()

                    if State.AntiCheatBypass then
                        if lowerMethod == "kick" or lowerMethod == "ban" then
                            return nil
                        end
                        if (lowerMethod == "fireserver" or lowerMethod == "invokeserver") and typeof(self) == "Instance" then
                            local rName = self.Name:lower()
                            if rName:find("anticheat") or rName:find("anti_cheat") or rName:find("ac_") or rName:find("exploit") or rName:find("flag") or rName:find("detect") then
                                return nil
                            end
                        end
                    end

                    if State.SilentAimEnabled and lowerMethod == "fireserver" and typeof(self) == "Instance" and self:IsA("RemoteEvent") then
                        if self.Name:lower() == "gunremote" and IsHoldingGun() then
                            local _, _, tHrp = GetMurdererTarget()
                            if tHrp then
                                local args = {...}
                                if #args == 0 then
                                    return oldNamecall(self, tHrp)
                                elseif typeof(args[1]) == "Vector3" then
                                    args[1] = tHrp.Position
                                    return oldNamecall(self, table.unpack(args))
                                elseif typeof(args[1]) == "CFrame" then
                                    args[1] = tHrp.CFrame
                                    return oldNamecall(self, table.unpack(args))
                                elseif typeof(args[1]) == "Instance" and args[1]:IsA("BasePart") then
                                    args[1] = tHrp
                                    return oldNamecall(self, table.unpack(args))
                                end
                            end
                        end
                    end
                end
                return oldNamecall(self, ...)
            end)
            setreadonly(mt, true)
        end
    end)
end)

local NoclipConnection = Services.RunService.Stepped:Connect(function()
    if not State.ScriptRunning then return end
    if (State.AutoCoinsV1 and State.FarmMethod == "Tween" and State.FarmMode == "Underground")
        or IsAnyFlingActive() or State.AutoKillSheriff or State.AutoKillInnocent then
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    end
end)

Services.RunService.Heartbeat:Connect(function()
    if not State.ScriptRunning then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        if State.AntiCheatBypass and not IsAnyFlingActive() and hrp.AssemblyLinearVelocity.Magnitude > 140 then
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
        if State.AntiFlingEnabled and not IsAnyFlingActive() and hrp.AssemblyLinearVelocity.Magnitude > 250 then
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
        if State.AntiSpinEnabled and not IsAnyFlingActive() and hrp.AssemblyAngularVelocity.Magnitude > 50 then
            hrp.AssemblyAngularVelocity = Vector3.zero
        end
    end
end)

local function GetCoinRemote()
    local success, result = pcall(function()
        local direct = Services.ReplicatedStorage:FindFirstChild("Coin_Server")
            or Services.ReplicatedStorage:FindFirstChild("Coins")
            or Services.ReplicatedStorage:FindFirstChild("Gold")
            or Services.ReplicatedStorage:FindFirstChild("Coin")
        if direct then return direct end

        for _, v in ipairs(Services.ReplicatedStorage:GetDescendants()) do
            if v:IsA("RemoteEvent") then
                local name = v.Name:lower()
                if name:find("coin_server") or name:find("coin") or name:find("gold") or name:find("collect") or name:find("candy") then
                    return v
                end
            end
        end
        return nil
    end)
    return success and result or nil
end

local CoinRemote = GetCoinRemote()
LocalPlayer.CharacterAdded:Connect(function()
    CoinRemote = GetCoinRemote()
end)

local function GetNearestCoin()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil, 0 end

    local nearest, shortDist = nil, math.huge
    local activeCount = 0

    for _, v in ipairs(Services.Workspace:GetDescendants()) do
        if v:IsA("BasePart") then
            local n = v.Name:lower()
            if n:find("coin") or n:find("gold") or n:find("candy") then
                if v.Size.Magnitude < 10 and v.Position.Y < 300 and v.Position.Y > -50 and v.Transparency < 0.95 and v.Parent ~= nil then
                    local inPlayer = false
                    for _, p in ipairs(Services.Players:GetPlayers()) do
                        if p.Character and v:IsDescendantOf(p.Character) then
                            inPlayer = true
                            break
                        end
                    end
                    if not inPlayer then
                        activeCount += 1
                        if not collectedCoins[v] then
                            local dist = (hrp.Position - v.Position).Magnitude
                            if dist < shortDist then
                                shortDist = dist
                                nearest = v
                            end
                        end
                    end
                end
            end
        end
    end

    if not nearest and activeCount > 0 then
        collectedCoins = {}
    end
    return nearest, shortDist
end

-- ==========================================
-- WINDUI SETUP (SAFE WRAPPER)
-- ==========================================
local Window = WindUI:CreateWindow({
    Title = "Pegasus Hub",
    Icon = "rbxassetid://6031075931",
    Author = "WindUi X Pegasus Hub",
    Folder = "PegasusHubMM2",
    Size = UDim2.fromOffset(580, 460),
    Theme = "Dark",
    Transparent = true
})

local function SafeTab(titleText, iconName)
    local ok, tab = pcall(function()
        return Window:Tab({ Title = titleText, Icon = iconName })
    end)
    if ok and tab then return tab end
    return Window:Tab({ Title = titleText })
end

local FarmTab = SafeTab("🪙 Farm & Visual", "coins")
local CombatTab = SafeTab("🎯 Combat & Aimbot", "crosshair")
local EmotesTab = SafeTab("🎭 Emotes (FE)", "smile")
local LanguageTab = SafeTab("🌐 Bahasa", "globe")
local ToolsTab = SafeTab("🛡️ Troll & Keamanan", "shield")

UiRefs.Tabs = {
    Farm = FarmTab,
    Combat = CombatTab,
    Emotes = EmotesTab,
    Language = LanguageTab,
    Tools = ToolsTab
}

local function AddToggle(tab, opts)
    local ok, elem = pcall(function()
        if tab.Toggle then
            return tab:Toggle(opts)
        elseif tab.Section then
            local sec = tab:Section({ Title = opts.Title })
            return sec.Toggle and sec:Toggle(opts)
        end
    end)
    return ok and elem or nil
end

local function AddDropdown(tab, opts)
    local ok, elem = pcall(function()
        if tab.Dropdown then
            return tab:Dropdown(opts)
        end
    end)
    return ok and elem or nil
end

local function AddButton(tab, opts)
    local ok, elem = pcall(function()
        if tab.Button then
            return tab:Button(opts)
        end
    end)
    return ok and elem or nil
end

local AutoCoinsV1Toggle = AddToggle(FarmTab, {
    Title = "🪙 Auto Coins V1 (Maks 40)",
    Desc = "Berhenti otomatis & kembali ke posisi awal saat mencapai 40 koin",
    Value = false,
    Callback = function(Value)
        State.AutoCoinsV1 = Value
        if Value then
            State.AutoCoinsV2 = false
            collectedCoins = {}
            State.MyCollectedCount = 0
            if not matchStartCFrame then
                CaptureMatchStartCFrame()
            end
        else
            ResetCharacterPhysics()
        end
    end
})

local AutoCoinsV2Toggle = AddToggle(FarmTab, {
    Title = "💰 Auto Coins V2",
    Desc = "Mengumpulkan koin dengan Safe Spot",
    Value = false,
    Callback = function(Value)
        State.AutoCoinsV2 = Value
        if Value then
            State.AutoCoinsV1 = false
            collectedCoins = {}
            State.MyCollectedCount = 0
        else
            ResetCharacterPhysics()
        end
    end
})

local MethodV1Dropdown = AddDropdown(FarmTab, {
    Title = "🍬 Metode V1",
    Values = {"Tween", "Teleport"},
    Value = "Tween",
    Callback = function(Option)
        State.FarmMethod = typeof(Option) == "table" and Option[1] or Option
    end
})

local ModeV1Dropdown = AddDropdown(FarmTab, {
    Title = "👻 Mode V1",
    Values = {"Normal", "Underground"},
    Value = "Normal",
    Callback = function(Option)
        State.FarmMode = typeof(Option) == "table" and Option[1] or Option
    end
})

local RoleEspToggle = AddToggle(FarmTab, {
    Title = "👁️ ESP Peran",
    Desc = "Menampilkan Murderer, Sheriff, dan Innocent",
    Value = false,
    Callback = function(Value)
        State.ESPEnabled = Value
        if not Value then
            for _, plr in ipairs(Services.Players:GetPlayers()) do
                if plr.Character then
                    local hl = plr.Character:FindFirstChild("CrypaxESPHighlight")
                    if hl then hl:Destroy() end
                end
            end
        end
    end
})

local GunDropEspToggle = AddToggle(FarmTab, {
    Title = "🔫 ESP Gun Drop",
    Desc = "Melacak posisi Gun Drop & label GUN DROP IS HERE",
    Value = false,
    Callback = function(Value)
        State.GunDropESPEnabled = Value
        if not Value then
            ClearGunDropESP()
        end
    end
})

local AutoTpGunToggle = AddToggle(FarmTab, {
    Title = "⚡ Auto Teleport Gun Drop (Jeda 1,1 Detik)",
    Desc = "Otomatis mengambil gun yang jatuh lalu kembali",
    Value = false,
    Callback = function(Value)
        State.AutoTeleportGunDrop = Value
    end
})

local SilentAimToggle = AddToggle(CombatTab, {
    Title = "🎯 Silent Aim (Lintas Ruangan ke Badan Murderer)",
    Desc = "Menampilkan tombol tembak Sheriff & mengarah ke badan Murderer",
    Value = false,
    Callback = function(Value)
        State.SilentAimEnabled = Value
        if ShootButtonFrame then
            ShootButtonFrame.Visible = Value and (GetPlayerRole(LocalPlayer) == "Sheriff")
        end
    end
})

local ShiftLockToggle = AddToggle(CombatTab, {
    Title = "🔒 Shift Lock Aim & Kunci Kamera",
    Desc = "Mengunci arah kamera ke HRP Murderer",
    Value = false,
    Callback = function(Value)
        State.ShiftLockAimEnabled = Value
    end
})

local EmoteSelectDropdown = AddDropdown(EmotesTab, {
    Title = "🎭 Pilih Emote",
    Values = {"Wave", "Cheer", "Laugh", "Dance 1", "Dance 2", "Dance 3", "Point", "Stadium"},
    Value = "Wave",
    Callback = function(Option)
        local chosen = typeof(Option) == "table" and Option[1] or Option
        if chosen and EmotePresets[chosen] then
            State.SelectedEmote = chosen
        end
    end
})

local EmoteLoopToggle = AddToggle(EmotesTab, {
    Title = "🔁 Ulangi Emote",
    Desc = "Memutar emote berulang hingga dihentikan",
    Value = true,
    Callback = function(Value)
        State.EmoteLoopEnabled = Value
        if activeEmoteTrack then
            pcall(function() activeEmoteTrack.Looped = Value end)
        end
    end
})

local PlayEmoteButton = AddButton(EmotesTab, {
    Title = "▶️ Mainkan Emote (FE)",
    Callback = function()
        PlayFeEmote(State.SelectedEmote, State.EmoteLoopEnabled)
    end
})

local StopEmoteButton = AddButton(EmotesTab, {
    Title = "⏹️ Hentikan Emote",
    Callback = function()
        StopCurrentEmote()
    end
})

local function ApplyLanguageUI(langName)
    State.SelectedLanguage = langName
    local pack = GetLangPack(langName)

    for key, tabObj in pairs(UiRefs.Tabs) do
        local tabTitle = pack[key .. "Tab"]
        if tabTitle and tabObj then
            pcall(function() if tabObj.SetTitle then tabObj:SetTitle(tabTitle) end end)
            pcall(function() tabObj.Title = tabTitle end)
        end
    end

    SetElementText(UiRefs.Elements.AutoCoinsV1, pack.AutoCoinsV1Title, pack.AutoCoinsV1Desc)
    SetElementText(UiRefs.Elements.AutoCoinsV2, pack.AutoCoinsV2Title, pack.AutoCoinsV2Desc)
    SetElementText(UiRefs.Elements.MethodV1, pack.MethodV1Title, nil)
    SetElementText(UiRefs.Elements.ModeV1, pack.ModeV1Title, nil)
    SetElementText(UiRefs.Elements.RoleEsp, pack.RoleEspTitle, pack.RoleEspDesc)
    SetElementText(UiRefs.Elements.GunDropEsp, pack.GunDropEspTitle, pack.GunDropEspDesc)
    SetElementText(UiRefs.Elements.AutoTpGun, pack.AutoTpGunTitle, pack.AutoTpGunDesc)
    SetElementText(UiRefs.Elements.SilentAim, pack.SilentAimTitle, pack.SilentAimDesc)
    SetElementText(UiRefs.Elements.ShiftLock, pack.ShiftLockTitle, pack.ShiftLockDesc)
    SetElementText(UiRefs.Elements.EmoteSelect, pack.EmoteSelectTitle, nil)
    SetElementText(UiRefs.Elements.EmoteLoop, pack.EmoteLoopTitle, pack.EmoteLoopDesc)
    SetElementText(UiRefs.Elements.PlayEmote, pack.PlayEmoteBtn, nil)
    SetElementText(UiRefs.Elements.StopEmote, pack.StopEmoteBtn, nil)
    SetElementText(UiRefs.Elements.SelectLang, pack.SelectLangTitle, nil)
    SetElementText(UiRefs.Elements.ApplyLang, pack.ApplyLangBtn, nil)
    SetElementText(UiRefs.Elements.FlingSpin, pack.FlingSpinTitle, pack.FlingSpinDesc)
    SetElementText(UiRefs.Elements.AutoFlingSheriff, pack.AutoFlingSheriffTitle, pack.AutoFlingSheriffDesc)
    SetElementText(UiRefs.Elements.AutoFlingMurder, pack.AutoFlingMurderTitle, pack.AutoFlingMurderDesc)
    SetElementText(UiRefs.Elements.AcBypass, pack.AcBypassTitle, pack.AcBypassDesc)
    SetElementText(UiRefs.Elements.AntiFling, pack.AntiFlingTitle, nil)
    SetElementText(UiRefs.Elements.AntiSpin, pack.AntiSpinTitle, nil)
    SetElementText(UiRefs.Elements.CopyCFrame, pack.CopyCFrameBtn, nil)
    SetElementText(UiRefs.Elements.CloseScript, pack.CloseScriptBtn, nil)

    if ShootButtonLabel then
        ShootButtonLabel.Text = pack.ShootBtnText
    end
end

local SelectLangDropdown = AddDropdown(LanguageTab, {
    Title = "🌐 Pilih Bahasa",
    Values = LanguageOptions,
    Value = "Indonesia",
    Callback = function(Option)
        local chosen = typeof(Option) == "table" and Option[1] or Option
        if chosen then
            ApplyLanguageUI(chosen)
        end
    end
})

local ApplyLangButton = AddButton(LanguageTab, {
    Title = "✅ Terapkan Bahasa",
    Callback = function()
        ApplyLanguageUI(State.SelectedLanguage)
        local pack = GetLangPack(State.SelectedLanguage)
        NotifyHub("Pegasus Hub", pack.LangAppliedMsg .. tostring(State.SelectedLanguage))
    end
})

local FlingSpinToggle = AddToggle(ToolsTab, {
    Title = "💥 Fling Spin (Tegak ~1,9 Studs di Belakang)",
    Desc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang target",
    Value = false,
    Callback = function(Value)
        State.FlingSpinEnabled = Value
        if not Value and not IsAnyFlingActive() then
            ResetCharacterPhysics()
        end
    end
})

local AutoFlingSheriffToggle = AddToggle(ToolsTab, {
    Title = "🔫 Auto Fling Sheriff",
    Desc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang Sheriff",
    Value = false,
    Callback = function(Value)
        State.AutoFlingSheriff = Value
        if not Value and not IsAnyFlingActive() then
            ResetCharacterPhysics()
        end
    end
})

local AutoFlingMurderToggle = AddToggle(ToolsTab, {
    Title = "🔪 Auto Fling Murderer",
    Desc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang Murderer",
    Value = false,
    Callback = function(Value)
        State.AutoFlingMurderer = Value
        if not Value and not IsAnyFlingActive() then
            ResetCharacterPhysics()
        end
    end
})

local AcBypassToggle = AddToggle(ToolsTab, {
    Title = "🛡️ Anti-Cheat Bypasser",
    Desc = "Memblokir kick/ban lokal, remote anti-cheat umum, & kecepatan tidak wajar",
    Value = true,
    Callback = function(Value)
        State.AntiCheatBypass = Value
    end
})

local AntiFlingToggle = AddToggle(ToolsTab, {
    Title = "🛡️ Anti Fling",
    Value = false,
    Callback = function(Value)
        State.AntiFlingEnabled = Value
    end
})

local AntiSpinToggle = AddToggle(ToolsTab, {
    Title = "🌀 Anti Spin",
    Value = false,
    Callback = function(Value)
        State.AntiSpinEnabled = Value
    end
})

local CopyCFrameButton = AddButton(ToolsTab, {
    Title = "📋 Salin CFrame Karakter",
    Callback = function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local pos = hrp.Position
            local result = string.format("CFrame.new(%.1f, %.1f, %.1f)", pos.X, pos.Y, pos.Z)
            pcall(function()
                if setclipboard then setclipboard(result) end
            end)
        end
    end
})

local CloseScriptButton = AddButton(ToolsTab, {
    Title = "❌ Tutup & Hentikan Script",
    Callback = function()
        State.ScriptRunning = false
        State.AutoCoinsV1 = false
        State.AutoCoinsV2 = false
        State.GunDropESPEnabled = false
        State.AutoTeleportGunDrop = false
        State.AntiCheatBypass = false
        State.SilentAimEnabled = false
        State.ShiftLockAimEnabled = false
        State.ESPEnabled = false
        State.FlingSpinEnabled = false
        State.AutoFlingSheriff = false
        State.AutoFlingMurderer = false
        StopCurrentEmote()
        ClearGunDropESP()
        if NoclipConnection then NoclipConnection:Disconnect() end
        if FpsGui then pcall(function() FpsGui:Destroy() end) end
        if ShootGui then pcall(function() ShootGui:Destroy() end) end
        ResetCharacterPhysics()
        UnlockCamera()
        pcall(function() Window:Destroy() end)
    end
})

UiRefs.Elements = {
    AutoCoinsV1 = AutoCoinsV1Toggle,
    AutoCoinsV2 = AutoCoinsV2Toggle,
    MethodV1 = MethodV1Dropdown,
    ModeV1 = ModeV1Dropdown,
    RoleEsp = RoleEspToggle,
    GunDropEsp = GunDropEspToggle,
    AutoTpGun = AutoTpGunToggle,
    SilentAim = SilentAimToggle,
    ShiftLock = ShiftLockToggle,
    EmoteSelect = EmoteSelectDropdown,
    EmoteLoop = EmoteLoopToggle,
    PlayEmote = PlayEmoteButton,
    StopEmote = StopEmoteButton,
    SelectLang = SelectLangDropdown,
    ApplyLang = ApplyLangButton,
    FlingSpin = FlingSpinToggle,
    AutoFlingSheriff = AutoFlingSheriffToggle,
    AutoFlingMurder = AutoFlingMurderToggle,
    AcBypass = AcBypassToggle,
    AntiFling = AntiFlingToggle,
    AntiSpin = AntiSpinToggle,
    CopyCFrame = CopyCFrameButton,
    CloseScript = CloseScriptButton
}

-- ==========================================
-- BACKGROUND LOOPS
-- ==========================================

task.spawn(function()
    while State.ScriptRunning do
        if IsAnyFlingActive() then
            pcall(function()
                local _, _, tHrp, tHum = nil, nil, nil, nil
                if State.AutoFlingMurderer then
                    _, _, tHrp, tHum = GetTargetByRole("Murderer")
                elseif State.AutoFlingSheriff then
                    _, _, tHrp, tHum = GetTargetByRole("Sheriff")
                elseif State.FlingSpinEnabled then
                    _, _, tHrp, tHum = GetNearestPlayerTarget()
                end

                if tHrp then
                    FlingAtTarget(tHrp, tHum)
                else
                    ResetCharacterPhysics()
                end
            end)
            Services.RunService.Heartbeat:Wait()
        else
            task.wait(0.25)
        end
    end
end)

task.spawn(function()
    while State.ScriptRunning do
        if State.ShiftLockAimEnabled then
            pcall(function()
                local _, _, tHrp = GetMurdererTarget()
                if tHrp then
                    Camera.CFrame = CFrame.new(Camera.CFrame.Position, tHrp.Position)
                end
            end)
            task.wait()
        else
            task.wait(0.3)
        end
    end
end)

task.spawn(function()
    while State.ScriptRunning do
        if State.GunDropESPEnabled then
            pcall(function()
                for _, obj in ipairs(Services.Workspace:GetDescendants()) do
                    if obj.Name:lower() == "gundrop" then
                        ApplyGunDropESP(obj)
                    end
                end
            end)
            task.wait(0.5)
        else
            task.wait(1)
        end
    end
end)

task.spawn(function()
    local hasTeleportedForGun = false
    while State.ScriptRunning do
        if State.AutoTeleportGunDrop then
            pcall(function()
                local gunDrop = nil
                for _, obj in ipairs(Services.Workspace:GetDescendants()) do
                    if obj.Name:lower() == "gundrop" and (obj:IsA("BasePart") or obj:IsA("Model")) then
                        gunDrop = GetGunDropAdornee(obj)
                        if gunDrop then break end
                    end
                end

                if gunDrop and not hasTeleportedForGun then
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")

                    if hrp and hum and hum.Health > 0 then
                        hasTeleportedForGun = true
                        local originalPos = hrp.CFrame

                        hum.PlatformStand = true
                        hrp.Anchored = false
                        hrp.CFrame = gunDrop.CFrame + Vector3.new(0, 4, 0)
                        hrp.AssemblyLinearVelocity = Vector3.new(0, -4, 0)

                        task.wait(1.1)

                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        hrp.CFrame = originalPos
                        hum.PlatformStand = false
                    end
                elseif not gunDrop then
                    hasTeleportedForGun = false
                end
            end)
            task.wait(0.5)
        else
            hasTeleportedForGun = false
            task.wait(1)
        end
    end
end)

task.spawn(function()
    while State.ScriptRunning do
        if State.ESPEnabled then
            pcall(function()
                for _, plr in ipairs(Services.Players:GetPlayers()) do
                    if plr ~= LocalPlayer and plr.Character then
                        local char = plr.Character
                        local hl = char:FindFirstChild("CrypaxESPHighlight")
                        if not hl then
                            hl = Instance.new("Highlight")
                            hl.Name = "CrypaxESPHighlight"
                            hl.Adornee = char
                            hl.Parent = char
                            hl.FillTransparency = 0.5
                            hl.OutlineTransparency = 0
                        end
                        local role = GetPlayerRole(plr)
                        if role == "Murderer" then
                            hl.FillColor = Color3.fromRGB(255, 50, 50)
                            hl.OutlineColor = Color3.fromRGB(255, 0, 0)
                        elseif role == "Sheriff" then
                            hl.FillColor = Color3.fromRGB(50, 100, 255)
                            hl.OutlineColor = Color3.fromRGB(0, 0, 255)
                        else
                            hl.FillColor = Color3.fromRGB(50, 255, 50)
                            hl.OutlineColor = Color3.fromRGB(0, 255, 0)
                        end
                    end
                end
            end)
            task.wait(0.5)
        else
            task.wait(1)
        end
    end
end)

task.spawn(function()
    while State.ScriptRunning do
        if State.AutoCoinsV1 then
            if State.MyCollectedCount >= MAX_BAG_COINS_V1 then
                State.AutoCoinsV1 = false
                if AutoCoinsV1Toggle and AutoCoinsV1Toggle.Set then
                    pcall(function() AutoCoinsV1Toggle:Set(false) end)
                end
                TeleportBackToMatchStart()
                task.wait(0.2)
                continue
            end

            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")

            if hrp and hum and hum.Health > 0 then
                if not matchStartCFrame then
                    matchStartCFrame = hrp.CFrame
                end
                if not CoinRemote or not CoinRemote.Parent then
                    CoinRemote = GetCoinRemote()
                end
                local coin = GetNearestCoin()
                if coin and coin.Parent then
                    local coinPos = coin.Position
                    collectedCoins[coin] = true

                    if State.FarmMethod == "Teleport" then
                        hum.PlatformStand = true
                        hrp.Anchored = false
                        hrp.CFrame = CFrame.new(coinPos + Vector3.new(0, 3, 0))
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        if CoinRemote and coin.Parent then
                            pcall(function() CoinRemote:FireServer(coin) end)
                        end
                        task.wait(0.15)
                    else
                        hrp.Anchored = false
                        hum.PlatformStand = false
                        local targetCF = State.FarmMode == "Underground"
                            and (CFrame.new(coinPos.X, coinPos.Y - 2.8, coinPos.Z) * CFrame.Angles(math.rad(90), 0, 0))
                            or CFrame.new(coinPos.X, coinPos.Y + 2, coinPos.Z)

                        local startCF = hrp.CFrame
                        local dist = (hrp.Position - targetCF.Position).Magnitude
                        local travelTime = math.max(dist / State.TweenSpeed, 0.05)
                        local elapsed = 0

                        while elapsed < travelTime and State.AutoCoinsV1 and coin.Parent and hum.Health > 0 do
                            local dt = task.wait()
                            elapsed += dt
                            hrp.CFrame = startCF:Lerp(targetCF, math.clamp(elapsed / travelTime, 0, 1))
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                        end

                        if CoinRemote and coin.Parent then
                            pcall(function() CoinRemote:FireServer(coin) end)
                        end
                    end

                    State.MyCollectedCount += 1
                    if State.MyCollectedCount >= MAX_BAG_COINS_V1 then
                        State.AutoCoinsV1 = false
                        if AutoCoinsV1Toggle and AutoCoinsV1Toggle.Set then
                            pcall(function() AutoCoinsV1Toggle:Set(false) end)
                        end
                        TeleportBackToMatchStart()
                    end
                else
                    task.wait(0.15)
                end
            else
                task.wait(0.5)
            end
        else
            task.wait(0.2)
        end
    end
end)

task.spawn(function()
    while State.ScriptRunning do
        if State.AutoCoinsV2 then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")

            if hrp and hum and hum.Health > 0 then
                if not CoinRemote or not CoinRemote.Parent then
                    CoinRemote = GetCoinRemote()
                end
                hum.PlatformStand = true
                local coin = GetNearestCoin()

                if coin and coin.Parent then
                    hrp.Anchored = false
                    local coinPos = coin.Position
                    collectedCoins[coin] = true

                    hrp.CFrame = CFrame.new(coinPos + Vector3.new(0, 3, 0))
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero

                    if CoinRemote and coin.Parent then
                        pcall(function() CoinRemote:FireServer(coin) end)
                    end

                    task.wait(State.CollectDelayV2)

                    if State.AutoCoinsV2 and hrp and hrp.Parent then
                        hrp.CFrame = SAFE_SPOT
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        hrp.Anchored = true
                        task.wait(State.WaitDelayV2)
                    end
                else
                    hrp.CFrame = SAFE_SPOT
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    hrp.Anchored = true
                    task.wait(0.2)
                end
            else
                task.wait(0.5)
            end
        else
            task.wait(0.2)
        end
    end
end)
