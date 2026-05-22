/**
 * Controller for the rateCardMaintenance LWC.
 * Provides selective, keyset-paginated search across ZVP_Rate_Card__c
 * with up to 7 business-user filters, plus inline-edit save.
 */
public with sharing class RateCardMaintenanceController {

    private static final Integer DEFAULT_PAGE_SIZE = 50;
    private static final Integer MAX_PAGE_SIZE     = 200;

    public class RateCardPage {
        @AuraEnabled public List<ZVP_Rate_Card__c> rows;
        @AuraEnabled public Id      lastSeenId;
        @AuraEnabled public Boolean hasMore;
        @AuraEnabled public Integer pageSize;
    }

    /**
     * Selective, paginated search.
     * Requires Franchise Account + Discount Promo to keep queries selective on a high-volume object.
     * Pagination is keyset-based (Id > lastSeenId) — safe for >2000 rows, no OFFSET cost.
     * Not cacheable: user-driven search with changing inputs; caching causes stale-error replays.
     */
    @AuraEnabled
    public static RateCardPage searchRateCards(Map<String, Object> filters, Id lastSeenId, Integer pageSize) {

        if (filters == null) {
            throw new AuraHandledException('Filters are required.');
        }

        String  rawFranchiseAccountId   = readString(filters, 'franchiseAccountId');
        String  rawSalesCampaignFormula = readString(filters, 'salesCampaignFormula');
        String  rawProductCode          = readString(filters, 'productCode');
        String  promo                   = readString(filters, 'promo');
        String  rawEffectiveDate      = readString(filters, 'effectiveDate');
        Decimal freqFrom              = readDecimal(filters, 'freqFrom');
        Decimal freqTo                = readDecimal(filters, 'freqTo');
        Decimal qtyFrom               = readDecimal(filters, 'qtyFrom');
        Decimal qtyTo                 = readDecimal(filters, 'qtyTo');

        if (String.isBlank(rawFranchiseAccountId) || String.isBlank(promo)) {
            String got = 'franchiseAccountId=' + rawFranchiseAccountId + ', promo=' + promo
                       + ' | keys=' + filters.keySet();
            AuraHandledException ex = new AuraHandledException(
                'Franchise Account and Discount Promo are required. Apex received: ' + got
            );
            ex.setMessage('Franchise Account and Discount Promo are required. Apex received: ' + got);
            throw ex;
        }

        Integer limitSize = (pageSize == null || pageSize <= 0) ? DEFAULT_PAGE_SIZE : Math.min(pageSize, MAX_PAGE_SIZE);
        Integer fetchSize = limitSize + 1; // fetch one extra to detect hasMore

        Id      franchiseAccountId   = (Id) rawFranchiseAccountId;
        String  productCode          = buildLikePattern(rawProductCode);
        String  salesCampaignFormula = buildLikePattern(rawSalesCampaignFormula);
        Date    effectiveDate        = String.isBlank(rawEffectiveDate) ? null : Date.valueOf(rawEffectiveDate);

        String soql =
            'SELECT Id, Name, ZVP_Franchise_Account__c, ZVP_Franchise_Account__r.Name, '
          + 'ZVP_Product__c, ZVP_Product__r.Name, ZVP_Product_Code__c, '
          + 'ZVP_Discount_Promo__c, ZVP_Sales_Campaign__c, ZVP_Sales_Campaign_Formula__c, '
          + 'ZVP_From_Frequency__c, ZVP_To_Frequency__c, '
          + 'ZVP_From_Quantity__c, ZVP_To_Quantity__c, '
          + 'ZVP_Rate__c, ZVP_Percentage_Rate__c, ZVP_Rate_Per_Qty__c, '
          + 'ZVP_Start_Date__c, ZVP_End_Date__c '
          + 'FROM ZVP_Rate_Card__c WHERE Id != null';

        if (franchiseAccountId   != null) soql += ' AND ZVP_Franchise_Account__c = :franchiseAccountId';
        if (productCode          != null) soql += ' AND ZVP_Product_Code__c LIKE :productCode';
        if (String.isNotBlank(promo))     soql += ' AND ZVP_Discount_Promo__c = :promo';
        if (salesCampaignFormula != null) soql += ' AND ZVP_Sales_Campaign_Formula__c LIKE :salesCampaignFormula';
        if (freqFrom           != null) soql += ' AND ZVP_To_Frequency__c >= :freqFrom';
        if (freqTo             != null) soql += ' AND ZVP_From_Frequency__c <= :freqTo';
        if (qtyFrom            != null) soql += ' AND ZVP_To_Quantity__c >= :qtyFrom';
        if (qtyTo              != null) soql += ' AND ZVP_From_Quantity__c <= :qtyTo';
        if (effectiveDate      != null) soql += ' AND ZVP_Start_Date__c <= :effectiveDate AND ZVP_End_Date__c >= :effectiveDate';
        if (lastSeenId         != null) soql += ' AND Id > :lastSeenId';

        soql += ' ORDER BY Id LIMIT :fetchSize';

        List<ZVP_Rate_Card__c> raw = Database.query(soql);

        RateCardPage page = new RateCardPage();
        page.pageSize = limitSize;
        page.hasMore  = raw.size() > limitSize;
        page.rows     = page.hasMore ? new List<ZVP_Rate_Card__c>(raw) : raw;
        if (page.hasMore) page.rows.remove(page.rows.size() - 1); // drop the extra row
        page.lastSeenId = page.rows.isEmpty() ? null : page.rows[page.rows.size() - 1].Id;
        return page;
    }

    /**
     * Apply inline edits from the datatable.
     * Returns the saved records (re-queried) so the UI can refresh.
     */
    @AuraEnabled
    public static List<ZVP_Rate_Card__c> saveRateCards(List<ZVP_Rate_Card__c> drafts) {
        if (drafts == null || drafts.isEmpty()) return new List<ZVP_Rate_Card__c>();

        Set<Id> ids = new Set<Id>();
        for (ZVP_Rate_Card__c r : drafts) {
            if (r.Id == null) {
                throw new AuraHandledException('Cannot save a row without an Id. Use bulk upload for inserts.');
            }
            ids.add(r.Id);
        }

        try {
            update drafts;
        } catch (DmlException e) {
            throw new AuraHandledException(e.getDmlMessage(0));
        }

        return [
            SELECT Id, Name, ZVP_Franchise_Account__c, ZVP_Franchise_Account__r.Name,
                   ZVP_Product__c, ZVP_Product__r.Name, ZVP_Product_Code__c,
                   ZVP_Discount_Promo__c, ZVP_Sales_Campaign__c, ZVP_Sales_Campaign_Formula__c,
                   ZVP_From_Frequency__c, ZVP_To_Frequency__c,
                   ZVP_From_Quantity__c, ZVP_To_Quantity__c,
                   ZVP_Rate__c, ZVP_Percentage_Rate__c, ZVP_Rate_Per_Qty__c,
                   ZVP_Start_Date__c, ZVP_End_Date__c
            FROM ZVP_Rate_Card__c
            WHERE Id IN :ids
        ];
    }

    /**
     * Returns { id, name } for the default Franchise Account, or null if not found.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getDefaultFranchise() {
        List<Account> accs = [
            SELECT Id, Name
            FROM Account
            WHERE Name = 'Valpak of Home Office'
            LIMIT 1
        ];
        if (accs.isEmpty()) return null;
        return new Map<String, String>{
            'id'   => accs[0].Id,
            'name' => accs[0].Name
        };
    }

    /**
     * Picklist values for the Discount Promo combobox.
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getPromoPicklistValues() {
        List<String> values = new List<String>();
        Schema.DescribeFieldResult dfr = ZVP_Rate_Card__c.ZVP_Discount_Promo__c.getDescribe();
        for (Schema.PicklistEntry pe : dfr.getPicklistValues()) {
            if (pe.isActive()) values.add(pe.getValue());
        }
        return values;
    }

    private static String readString(Map<String, Object> m, String key) {
        Object v = m.get(key);
        if (v == null) return null;
        String s = String.valueOf(v);
        return String.isBlank(s) ? null : s;
    }

    private static Decimal readDecimal(Map<String, Object> m, String key) {
        Object v = m.get(key);
        if (v == null) return null;
        if (v instanceof Decimal)  return (Decimal) v;
        if (v instanceof Integer)  return Decimal.valueOf((Integer) v);
        if (v instanceof Long)     return Decimal.valueOf((Long) v);
        if (v instanceof Double)   return Decimal.valueOf((Double) v);
        if (v instanceof String) {
            String s = (String) v;
            return String.isBlank(s) ? null : Decimal.valueOf(s);
        }
        return null;
    }

    /**
     * Converts a user-typed pattern into a SOQL LIKE pattern.
     * `*` is treated as the wildcard. If no wildcard is provided, defaults to contains (`%input%`).
     * Returns null for blank input.
     */
    private static String buildLikePattern(String raw) {
        if (String.isBlank(raw)) return null;
        String s = raw.trim();
        if (s.contains('*')) {
            return s.replace('*', '%');
        }
        return '%' + s + '%';
    }
}