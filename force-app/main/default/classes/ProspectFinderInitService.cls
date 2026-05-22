public with sharing class ProspectFinderInitService {

    public class InitDTO {
        @AuraEnabled public Boolean requiresAccess;
        @AuraEnabled public String message;

        @AuraEnabled public Boolean mustSelectFranchise;
        @AuraEnabled public List<FranchiseDTO> franchises;

        @AuraEnabled public String selectedFranchiseId;
        @AuraEnabled public String selectedFranchiseNumber;

        @AuraEnabled public List<OptionDTO> categoryOptions;
        @AuraEnabled public Map<String, List<OptionDTO>> subCategoryOptionsByCategory;

        @AuraEnabled public String defaultCategory;
        @AuraEnabled public String defaultSubCategory;
    }

    public class FranchiseDTO {
        @AuraEnabled public String id;
        @AuraEnabled public String label;            
        @AuraEnabled public String franchiseNumber;  
    }

    public class OptionDTO {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        public OptionDTO() {}
        public OptionDTO(String v, String l){ value = v; label = l; }
    }

    @AuraEnabled(cacheable=true)
    public static InitDTO getInit() {
        InitDTO dto = new InitDTO();
        dto.requiresAccess = true;
        dto.mustSelectFranchise = false;
        dto.franchises = new List<FranchiseDTO>();

        // Find active franchise staff for current user
        List<ZVP_UserStaff__c> staff = [
            SELECT ZVP_Account__c, ZVP_Account__r.AccountNumber, ZVP_Account__r.Name
            FROM ZVP_UserStaff__c
            WHERE ZVP_User__c = :UserInfo.getUserId()
              AND ZVP_Account__r.Type = 'Franchise'
              AND ZVP_Active__c = true
              AND Name != ''
            ORDER BY ZVP_Account__r.AccountNumber, ZVP_Account__r.Name
        ];

        if (staff.isEmpty()) {
    dto.requiresAccess = false;
    dto.message =
        'Your User Account is not associated with any franchise. You are not allowed to add leads.';
    // DO NOT return here — still build picklists
} else {
    // Build unique franchise options
    Map<Id, FranchiseDTO> uniq = new Map<Id, FranchiseDTO>();
    for (ZVP_UserStaff__c us : staff) {
        if (us.ZVP_Account__c == null || uniq.containsKey(us.ZVP_Account__c)) continue;

        FranchiseDTO f = new FranchiseDTO();
        f.id = (String) us.ZVP_Account__c;
        f.franchiseNumber = us.ZVP_Account__r.AccountNumber;
        f.label = us.ZVP_Account__r.AccountNumber + ' - ' + us.ZVP_Account__r.Name;
        uniq.put(us.ZVP_Account__c, f);
    }
    dto.franchises.addAll(uniq.values());

    if (dto.franchises.size() == 1) {
        dto.selectedFranchiseId = dto.franchises[0].id;
        dto.selectedFranchiseNumber = dto.franchises[0].franchiseNumber;
    } else {
        dto.mustSelectFranchise = true;
    }
}

// build Category/SubCategory
buildNaicPicklists(dto);

return dto;
    }

    private static void buildNaicPicklists(InitDTO dto) {
        List<ZVP_NAIC__c> allNaic = [
            SELECT NAIC__c, ZVP_Category1_Name__c, ZVP_Category2_Name__c, ZVP_Category1_ID__c
            FROM ZVP_NAIC__c
            WHERE ZVP_Category1_ID__c < 10
            ORDER BY ZVP_Category1_ID__c, ZVP_Category2_Name__c
        ];

        dto.categoryOptions = new List<OptionDTO>();
        dto.subCategoryOptionsByCategory = new Map<String, List<OptionDTO>>();

        // Always include All
        dto.categoryOptions.add(new OptionDTO('All','All'));
        dto.subCategoryOptionsByCategory.put('All', new List<OptionDTO>{ new OptionDTO('All','All') });

        // cat1 -> set(cat2)
        Map<String, Set<String>> cat1ToCat2 = new Map<String, Set<String>>();
        for (ZVP_NAIC__c n : allNaic) {
            if (String.isBlank(n.NAIC__c) || n.NAIC__c.length() != 6 || !n.NAIC__c.isNumeric()) continue;

            String c1 = n.ZVP_Category1_Name__c;
            String c2 = n.ZVP_Category2_Name__c;

            if (String.isBlank(c1)) continue;
            if (!cat1ToCat2.containsKey(c1)) cat1ToCat2.put(c1, new Set<String>());
            if (!String.isBlank(c2)) cat1ToCat2.get(c1).add(c2);
        }

        List<String> cat1s = new List<String>(cat1ToCat2.keySet());
        cat1s.sort();

        for (String c1 : cat1s) {
            dto.categoryOptions.add(new OptionDTO(c1, c1));

            List<OptionDTO> subs = new List<OptionDTO>();
            subs.add(new OptionDTO('All','All'));

            List<String> c2s = new List<String>(cat1ToCat2.get(c1));
            c2s.sort();
            for (String c2 : c2s) subs.add(new OptionDTO(c2, c2));

            dto.subCategoryOptionsByCategory.put(c1, subs);
        }

        // Defaults
        dto.defaultCategory = 'All';
        for (OptionDTO opt : dto.categoryOptions) {
            if (opt.value != null && opt.value.toLowerCase().contains('dining')) {
                dto.defaultCategory = opt.value;
                break;
            }
        }
        dto.defaultSubCategory = 'All';
    }
}