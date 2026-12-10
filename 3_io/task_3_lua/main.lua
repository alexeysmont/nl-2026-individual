local contacts_path = "contacts.tsv"
local file_not_found = 2

local function load_contacts()
    local file, open_error, error_code = io.open(contacts_path, "r")
    if not file then
        if error_code == file_not_found then
            return {}
        end
        return nil, open_error
    end

    local contacts = {}
    local line_number = 0
    while true do
        local line, read_error = file:read("*l")
        if not line then
            file:close()
            if read_error then
                return nil, read_error
            end
            return contacts
        end

        line_number = line_number + 1
        if line:sub(-1) == "\r" then
            line = line:sub(1, -2)
        end

        if line ~= "" then
            -- одна запись содержит два непустых поля, разделённых табуляцией
            local name, phone = line:match("^([^\t]+)\t([^\t]+)$")
            if not name then
                file:close()
                return nil, "неверный формат записи в строке " .. line_number
            end
            contacts[#contacts + 1] = { name = name, phone = phone }
        end
    end
end

local function save_contacts(contacts, new_contact)
    local temp_path = contacts_path .. ".tmp"
    local file, open_error = io.open(temp_path, "w")
    if not file then
        return nil, open_error
    end

    local lines = {}
    for _, contact in ipairs(contacts) do
        lines[#lines + 1] = contact.name .. "\t" .. contact.phone .. "\n"
    end
    lines[#lines + 1] = new_contact.name .. "\t" .. new_contact.phone .. "\n"

    local contents = table.concat(lines)
    local written, write_error = file:write(contents)
    local closed, close_error = file:close()
    if not written or not closed then
        os.remove(temp_path)
        return nil, write_error or close_error
    end

    local renamed, rename_error = os.rename(temp_path, contacts_path)
    if not renamed then
        os.remove(temp_path)
        return nil, rename_error
    end
    return true
end

local function prompt(message)
    io.write(message)
    io.flush()
    local value = io.read("*l")
    if value then
        return value:match("^%s*(.-)%s*$")
    end
end

local function print_contact(contact)
    print(contact.name .. " — " .. contact.phone)
end

local function show_contacts(contacts, query)
    local found = false
    for _, contact in ipairs(contacts) do
        if not query or contact.name:find(query, 1, true) then
            print_contact(contact)
            found = true
        end
    end

    if not found then
        if query then
            print("контакты не найдены")
        else
            print("список контактов пуст")
        end
    end
end

local function add_contact(contacts)
    local name = prompt("имя: ")
    if not name then
        return false
    end
    local phone = prompt("телефон: ")
    if not phone then
        return false
    end

    local has_empty_field = name == "" or phone == ""
    local has_tab = name:find("\t", 1, true) or phone:find("\t", 1, true)
    if has_empty_field or has_tab then
        print("имя и телефон должны быть непустыми и без табуляции")
        return true
    end

    local contact = { name = name, phone = phone }
    local saved, save_error = save_contacts(contacts, contact)
    if saved then
        contacts[#contacts + 1] = contact
        print("контакт добавлен")
    else
        io.stderr:write("не удалось сохранить контакт: ", save_error, "\n")
    end
    return true
end

local contacts, load_error = load_contacts()
if not contacts then
    io.stderr:write("не удалось загрузить контакты: ", load_error, "\n")
    os.exit(1)
end

while true do
    print()
    print("1 — добавить контакт")
    print("2 — найти по имени")
    print("3 — показать все контакты")
    print("0 — выйти")
    local choice = prompt("выбери действие: ")

    if not choice or choice == "0" then
        break
    elseif choice == "1" then
        if not add_contact(contacts) then
            break
        end
    elseif choice == "2" then
        local query = prompt("имя или часть имени: ")
        if not query then
            break
        elseif query == "" then
            print("введи имя или часть имени")
        else
            show_contacts(contacts, query)
        end
    elseif choice == "3" then
        show_contacts(contacts)
    else
        print("выбери действие от 0 до 3")
    end
end
