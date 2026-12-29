// Windows file picker and browser launch for Bloodview.
#include <windows.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

// Shows the Windows picker: 0 opens a file, 1 opens a folder, 2 names a new file. Writes the chosen UTF-8 path to `out`.
// For kind 2, `out` holds the folder to start in. Returns the length, 0 when cancelled, or -1 on failure.
int32_t bloodview_pick(int32_t kind, uint8_t *out, size_t cap) {
    HRESULT init = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    int32_t result = -1;
    IFileDialog *dlg = NULL;
    HRESULT hr = CoCreateInstance(kind == 2 ? &CLSID_FileSaveDialog : &CLSID_FileOpenDialog, NULL, CLSCTX_INPROC_SERVER, &IID_IFileDialog, (void **)&dlg);
    if (SUCCEEDED(hr)) {
        DWORD opts = 0;
        dlg->lpVtbl->GetOptions(dlg, &opts);
        opts |= FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST;
        if (kind == 2) {
            // The app opens a file that already exists and never replaces it, so there is nothing to confirm.
            opts &= ~(DWORD)FOS_OVERWRITEPROMPT;
            COMDLG_FILTERSPEC type = { L"Markdown", L"*.md" };
            dlg->lpVtbl->SetFileTypes(dlg, 1, &type);
            dlg->lpVtbl->SetDefaultExtension(dlg, L"md");
            dlg->lpVtbl->SetFileName(dlg, L"Untitled.md");
            dlg->lpVtbl->SetTitle(dlg, L"New file");
            wchar_t start[4096];
            IShellItem *dir = NULL;
            if (out[0] && MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)out, -1, start, 4096) > 0) {
                for (wchar_t *p = start; *p; p++) if (*p == L'/') *p = L'\\';
                if (SUCCEEDED(SHCreateItemFromParsingName(start, NULL, &IID_IShellItem, (void **)&dir))) {
                    dlg->lpVtbl->SetFolder(dlg, dir);
                    dir->lpVtbl->Release(dir);
                }
            }
        } else if (kind == 1) {
            opts |= FOS_PICKFOLDERS;
        } else {
            COMDLG_FILTERSPEC types[2] = {
                { L"Markdown", L"*.md;*.markdown;*.mdown;*.mkd" },
                { L"All files", L"*.*" },
            };
            dlg->lpVtbl->SetFileTypes(dlg, 2, types);
        }
        dlg->lpVtbl->SetOptions(dlg, opts);
        hr = dlg->lpVtbl->Show(dlg, GetActiveWindow());
        if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
            result = 0;
        } else if (SUCCEEDED(hr)) {
            IShellItem *item = NULL;
            if (SUCCEEDED(dlg->lpVtbl->GetResult(dlg, &item))) {
                PWSTR path = NULL;
                if (SUCCEEDED(item->lpVtbl->GetDisplayName(item, SIGDN_FILESYSPATH, &path))) {
                    int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path, -1, (char *)out, (int)cap, NULL, NULL);
                    if (n > 1) result = n - 1;
                    CoTaskMemFree(path);
                }
                item->lpVtbl->Release(item);
            }
        }
        dlg->lpVtbl->Release(dlg);
    }
    if (SUCCEEDED(init)) CoUninitialize();
    return result;
}

static int has_prefix(const char *s, const char *prefix) {
    return _strnicmp(s, prefix, strlen(prefix)) == 0;
}

// Opens a web or mail address in the default app. Every other scheme is refused, because
// ShellExecute would otherwise run local programs named by a document.
int32_t bloodview_open_url(const uint8_t *url, size_t len) {
    char text[2048];
    wchar_t wide[2048];
    if (len == 0 || len >= sizeof text) return -1;
    memcpy(text, url, len);
    text[len] = 0;
    if (strlen(text) != len) return -1;
    for (size_t i = 0; i < len; i++) {
        if ((unsigned char)text[i] <= ' ' || text[i] == '"') return -1;
    }
    if (!has_prefix(text, "https://") && !has_prefix(text, "http://") && !has_prefix(text, "mailto:")) return -1;
    if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text, -1, wide, 2048) == 0) return -1;
    return (INT_PTR)ShellExecuteW(NULL, L"open", wide, NULL, NULL, SW_SHOWNORMAL) > 32 ? 0 : -1;
}

// Asks about unsaved changes. Kind 0: 1 saves, 2 does not save, 0 stays.
// Kind 1, when another program changed the file: 1 overwrites it, 0 stays.
int32_t bloodview_ask(int32_t kind, const uint8_t *name, size_t len) {
    wchar_t wide[512];
    wchar_t text[1024];
    int n = len > 0 && len < 1500 ? MultiByteToWideChar(CP_UTF8, 0, (const char *)name, (int)len, wide, 511) : 0;
    wide[n > 0 ? n : 0] = 0;
    const wchar_t *file = n > 0 ? wide : L"this file";
    if (kind == 1) {
        wsprintfW(text, L"Another program changed %s after you opened it.\n\nReplace those changes with yours?", file);
        return MessageBoxW(GetActiveWindow(), text, L"Bloodview Full", MB_YESNO | MB_ICONWARNING | MB_DEFBUTTON2) == IDYES ? 1 : 0;
    }
    wsprintfW(text, L"Save your changes to %s?", file);
    int got = MessageBoxW(GetActiveWindow(), text, L"Bloodview Full", MB_YESNOCANCEL | MB_ICONWARNING);
    return got == IDYES ? 1 : got == IDNO ? 2 : 0;
}
