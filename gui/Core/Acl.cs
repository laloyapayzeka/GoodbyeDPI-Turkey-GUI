using System.Security.AccessControl;
using System.Security.Principal;

namespace Hub;

/// <summary>
/// Yükseltilmiş yetkiyle çalıştırılacak dosyaların (GoodbyeDPI hizmeti SYSTEM olarak, arayüz en yüksek
/// yetkili görevle) yönetici olmayan biri tarafından değiştirilemeyeceğini denetler. Aksi halde o kişi
/// dosyayı değiştirip yönetici/SYSTEM yetkisi kazanabilir.
/// </summary>
static class Acl
{
    // Yazma/dosya oluşturma, silme, izin ya da sahiplik değiştirme; ham GENERIC_WRITE ve GENERIC_ALL dahil.
    const int UnsafeRights = (int)(FileSystemRights.Write | FileSystemRights.Delete |
        FileSystemRights.DeleteSubdirectoriesAndFiles | FileSystemRights.ChangePermissions |
        FileSystemRights.TakeOwnership) | 0x40000000 | 0x10000000;

    static readonly SecurityIdentifier[] Trusted =
    [
        new(WellKnownSidType.LocalSystemSid, null),
        new(WellKnownSidType.BuiltinAdministratorsSid, null),
        // NT SERVICE\TrustedInstaller
        new("S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464"),
    ];

    /// <summary>Verilen klasör ve dosyaların hiçbiri yönetici olmayanlarca değiştirilemiyorsa true.</summary>
    public static bool AdminOnly(IEnumerable<string> paths)
    {
        try
        {
            var any = false;
            foreach (var p in paths)
            {
                any = true;
                if (!AdminOnly(p)) return false;
            }
            return any;
        }
        catch { return false; } // okunamıyorsa güvenli sayma
    }

    static bool AdminOnly(string path)
    {
        FileSystemSecurity sec = Directory.Exists(path)
            ? new DirectoryInfo(path).GetAccessControl()
            : new FileInfo(path).GetAccessControl();

        // NULL veya eksik DACL herkesin tam erişimi anlamına gelebilir.
        var sd = new RawSecurityDescriptor(sec.GetSecurityDescriptorBinaryForm(), 0);
        if ((sd.ControlFlags & ControlFlags.DiscretionaryAclPresent) == 0 || sd.DiscretionaryAcl is null)
            return false;

        // Sahip, izinleri her zaman değiştirebilir.
        if (!IsTrusted(sec.GetOwner(typeof(SecurityIdentifier)))) return false;

        foreach (FileSystemAccessRule r in sec.GetAccessRules(true, true, typeof(SecurityIdentifier)))
        {
            if (r.AccessControlType != AccessControlType.Allow) continue;
            if ((r.PropagationFlags & PropagationFlags.InheritOnly) != 0) continue; // sadece alt öğelere uygulanır
            if (((int)r.FileSystemRights & UnsafeRights) == 0) continue;
            if (!IsTrusted(r.IdentityReference)) return false;
        }
        return true;
    }

    static bool IsTrusted(IdentityReference? id) => id is SecurityIdentifier sid && Trusted.Contains(sid);
}
