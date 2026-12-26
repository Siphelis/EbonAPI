local _, ns = ...
local P = {}
ns.Presets = P

local function Trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function famille_de(famille)
    local db = ns.Db()
    local f = db[famille]
    if not f then
        f = {}
        db[famille] = f
    end
    if not f.presets then
        f.presets = {}
    end
    return f
end

local function index_valide(liste, i)
    return type(i) == "number" and i >= 1 and i == math.floor(i) and liste[i] ~= nil
end

local function index_actif(f)
    local a = f.active
    if type(a) == "number" and index_valide(f.presets, a) then
        return a
    end
    return nil
end

function P.Bar(famille)
    local f = famille_de(famille)
    f.bar = f.bar or {}
    return f.bar
end

function P.List(famille)
    return famille_de(famille).presets
end

function P.Get(famille, i)
    local liste = famille_de(famille).presets
    if index_valide(liste, i) then
        return liste[i]
    end
    return nil
end

function P.ActiveIndex(famille)
    return index_actif(famille_de(famille))
end

function P.Active(famille)
    local f = famille_de(famille)
    local i = index_actif(f)
    if i then
        return f.presets[i]
    end
    return nil
end

function P.Create(famille, nom, icone, valeurs)
    local f = famille_de(famille)
    local n = type(nom) == "string" and Trim(nom) or nom
    local reglage = { name = n, icon = icone }
    if valeurs then
        for cle, valeur in pairs(valeurs) do
            if cle ~= "name" and cle ~= "icon" then
                reglage[cle] = valeur
            end
        end
    end
    table.insert(f.presets, reglage)
    local i = #f.presets
    f.active = i
    return i, reglage
end

function P.Activate(famille, i)
    local f = famille_de(famille)
    if not index_valide(f.presets, i) then
        return nil
    end
    f.active = i
    return f.presets[i]
end

function P.Rename(famille, i, nom)
    local f = famille_de(famille)
    if not index_valide(f.presets, i) then
        return false
    end
    if type(nom) ~= "string" then
        return false
    end
    local n = Trim(nom)
    if n == "" then
        return false
    end
    f.presets[i].name = n
    return true
end

function P.SetIcon(famille, i, icone)
    local f = famille_de(famille)
    if not index_valide(f.presets, i) then
        return false
    end
    f.presets[i].icon = icone
    return true
end

function P.Delete(famille, i)
    local f = famille_de(famille)
    if not index_valide(f.presets, i) then
        return false
    end
    table.remove(f.presets, i)
    local a = f.active
    if type(a) == "number" then
        if a == i then
            f.active = nil
        elseif a > i then
            f.active = a - 1
        end
    end
    return true
end

function P.Write(famille, champ, valeur)
    local f = famille_de(famille)
    local i = index_actif(f)
    if not i or champ == nil then
        return false
    end
    f.presets[i][champ] = valeur
    return true
end
