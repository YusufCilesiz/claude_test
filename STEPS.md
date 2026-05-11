# Z_SD_VISIT — Adımlar

Bu klasör artık **tam bir abapGit repo iskeleti**. Tüm DDIC nesneleri
(domain, dtel, tablo, mesaj sınıfı) XML olarak yazıldı — SE11/SE91'de
elle açman gerekmiyor.

---

## 1. GitHub'da Repo Aç

GitHub.com'da yeni repo:
- Ad: `zsdvisitmgmt` (veya istediğin)
- Public/Private — sen seç
- README, .gitignore, license **EKLEME** (boş başlasın)

URL'i kopyala (örn. `https://github.com/<user>/zsdvisitmgmt.git`).

---

## 2. Bu Klasörü Repo'ya Çevir

PowerShell'de:

```powershell
cd $HOME\Documents\sap-projects\z_rap_apps\z_sd_visit
git init
git add .
git commit -m "Initial: Z_SD_VISIT RAP application"
git branch -M main
git remote add origin https://github.com/<user>/zsdvisitmgmt.git
git push -u origin main
```

> `<user>` yerine senin GitHub kullanıcı adın.

---

## 3. Eclipse'te Boş Paket Aç

- ABAP Project → **New → ABAP Package**
- Name: `Z_SD_VISIT_MGMT`
- Description: `Müşteri Ziyaret Defteri RAP`
- Software Component: `HOME` (veya müşteri default'u)
- Package Type: **Development**
- Transport: **Yeni transport request oluştur**

---

## 4. abapGit ile Repo'yu Bağla

Eclipse'te:
- View → abapGit Repositories
- New Online Repository
- URL: `https://github.com/<user>/zsdvisitmgmt.git`
- Branch: `main`
- Package: `Z_SD_VISIT_MGMT`
- Transport: Bir önceki transport request

**Pull** → tüm nesneler inactive olarak gelir.

---

## 5. Aktivasyon Sırası

Eclipse'te Project Explorer'da `Z_SD_VISIT_MGMT` paketini aç ve
**bu sırayla** aktive et (her grubu birlikte seçip Ctrl+F3):

1. **Mesaj sınıfı** — `Z_SD_VISIT`
2. **Domainler** — `ZSD_VISIT_TYPE`, `ZSD_VISIT_STATUS`, `ZSD_NOTE_CATEGORY`
3. **Data Element'ler** — 8 tanesi (ZSD_VISIT_ID, ZSD_NOTE_ID, ...)
4. **Tablolar** — `ZSD_VISIT`, `ZSD_VISIT_NOTE`
5. **CDS R-views** — `Z_R_VISIT`, `Z_R_VISITNOTE`
6. **CDS I-views** — `Z_I_VISIT`, `Z_I_VISITNOTE`
7. **CDS C-views** — `Z_C_VISIT`, `Z_C_VISITNOTE`
8. **Metadata Extensions** — `Z_C_VISIT`, `Z_C_VISITNOTE` (ddlx)
9. **Behavior Definition** — `Z_R_VISIT` (implementation)
10. **Behavior Pool** — `ZBP_R_VISIT` (class)
11. **Behavior Definition** — `Z_C_VISIT` (projection)
12. **Service Definition** — `Z_SD_VISIT`
13. **Service Binding** — `Z_UI_VISIT`

---

## 6. Hata Çözümü

### "Master language mismatch"
Sistemin master language'i `E` değilse `.abapgit.xml` dosyasını düzenle:
- Sistem `D` ise → `<MASTER_LANGUAGE>D</MASTER_LANGUAGE>`
- Sistem `T` ise → `<MASTER_LANGUAGE>T</MASTER_LANGUAGE>`
Sonra DDIC XML'lerindeki `<DDLANGUAGE>E</DDLANGUAGE>` ifadelerini de aynı şekilde değiştir
(VS Code'da Ctrl+Shift+H ile find-replace).

### Service binding pull'da hata verirse
SRVB XML formatı abapGit sürümleri arasında değişebilir. Hata alırsan
`z_ui_visit.srvb.xml` dosyasını sil, repo'yu güncelle, sonra Eclipse'te
elle oluştur:
- `Z_SD_VISIT_MGMT` → New → Service Binding
- Name: `Z_UI_VISIT`
- Binding Type: **OData V4 - UI**
- Service Definition: `Z_SD_VISIT`
- Aktive et → "Service URL" mavi link → tıkla → Fiori preview açılır

### "CDS view I_Customer not found"
`Z_I_Visit.ddls.asddls` içinde `I_Customer` association var. Bu, S/4HANA'nın
released business partner view'ı. Sisteminde yoksa:
1. Ya bu satırı geçici olarak kapat (`// association ... to I_Customer ...`)
2. Ya da yerine `Z_R_KNA1_BASIC` gibi kendi customer view'ını yaz

### "field SYSUUID_X16 not found"
SYSUUID_X16 7.55'te mevcut. Daha eski release'lerde `SYSUUID_C32` veya
`UUID` kullan. Data element'lerin DOMNAME'ini değiştir.

---

## 7. Test

Eclipse'te Project Explorer:
- `ZBP_R_VISIT` üstüne sağ tıkla → **Run As → ABAP Unit Test**
- 5 test yeşil olmalı

Test cases:
- `determination_sets_owner_and_status`
- `validate_customer_initial_fails`
- `validate_customer_unknown_fails`
- `validate_visit_date_past_fails`
- `validate_outcome_required`

---

## 8. Fiori Preview

Aktivasyon başarılı → Service Binding `Z_UI_VISIT` ekranı → mavi
**Service URL** linkine tıkla → Fiori Elements list/object page açılır.

Test verisi yok, ama "Create" diyebilirsin:
- KNA1'den bir müşteri kodu seç (örn. `0000001000`)
- Bugün veya sonraki bir tarih
- Type: PLANNED
- Status'u boş bırak (auto-set)
- Subject: "İlk test ziyareti"
- Save → draft olarak kaydedilir
- Activate → DB'ye yazılır, SalesRep otomatik sy-uname olur

---

## Tüm Dosyaların Listesi

**Kaynak dosyalar (yazılı kod):**
- `z_r_visit.ddls.asddls`, `z_r_visitnote.ddls.asddls`
- `z_i_visit.ddls.asddls`, `z_i_visitnote.ddls.asddls`
- `z_c_visit.ddls.asddls`, `z_c_visitnote.ddls.asddls`
- `z_c_visit.ddlx.asddlxs`, `z_c_visitnote.ddlx.asddlxs`
- `z_r_visit.bdef.asbdef`, `z_c_visit.bdef.asbdef`
- `zbp_r_visit.clas.abap`
- `zbp_r_visit.clas.locals_imp.abap`
- `zbp_r_visit.clas.testclasses.abap`
- `z_sd_visit.srvd.srvdsrv`

**Metadata XML'leri (abapGit'in pull için gerekli):**
- `.abapgit.xml` (repo root)
- `package.devc.xml`
- `z_sd_visit.msag.xml` (mesaj sınıfı)
- 3 `.doma.xml` (domain)
- 8 `.dtel.xml` (data element)
- 2 `.tabl.xml` (tablo)
- Her kaynak için companion `.xml` (ddls, ddlx, bdef, clas, srvd)
- `z_ui_visit.srvb.xml` (service binding)

Toplam **~36 dosya**.
