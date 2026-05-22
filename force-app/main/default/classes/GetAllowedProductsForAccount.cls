public with sharing class GetAllowedProductsForAccount {

    public class Request {
        @InvocableVariable(required=true)
        public Id accountId;
    }

    public class Response {
        @InvocableVariable
        public Id accountId;

        @InvocableVariable
        public List<ProductPayload> products;
    }

    public class ProductPayload {
        @InvocableVariable
        public Id Id;

        @InvocableVariable
        public Id productId;

        @InvocableVariable
        public String productName;

        @InvocableVariable
        public String productCode;

        public ProductPayload(SBQQ__ProductOption__c po) {
            this.Id = po.Id;
            this.productId = po.SBQQ__OptionalSKU__c;
            this.productName = po.SBQQ__OptionalSKU__r.Name;     
            this.productCode = po.SBQQ__OptionalSKU__r.ProductCode;
        
        }
    }

    @InvocableMethod(label='Get Allowed Products' description='Returns explicitly allowed products for given Account(s), no fallback.')
    public static List<Response> invoke(List<Request> requests) {
        Id accountId ;
        for (Request r : requests) {
            if (r.accountId != null) accountId = r.accountId;
        }

        // Map to collect allowed products per account
        //Map<Id, List<Product2>> accountToProducts = new Map<Id, List<Product2>>();
        SimpleQuoteController.SimpleQuoteDefaults sqDef = SimpleQuoteController.getDefaults( accountId);
/*
        // Query explicit allowed products via junction object
        List<Allowed_Product__c> allowedLinks = [
            SELECT Account__c, Product__c,
                   Product__r.Id, Product__r.Name, Product__r.ProductCode, Product__r.IsActive
            FROM Allowed_Product__c
            WHERE Account__c IN :accountIds
              AND Product__r.IsActive = true
        ];

        for (Allowed_Product__c link : allowedLinks) {
            if (link.Account__c == null || link.Product__r == null) continue;
            accountToProducts.putIfAbsent(link.Account__c, new List<Product2>());
            accountToProducts.get(link.Account__c).add(link.Product__r);
        }
*/
        
        // Build response list in request order
        List<Response> outputs = new List<Response>();
        for (Request req : requests) {
            Response res = new Response();
            res.accountId = req.accountId;
            List<ProductPayload> payloads = new List<ProductPayload>();
            if (sqDef.products != null && !sqDef.products.isEmpty()) {
                for (SBQQ__ProductOption__c po : sqDef.products) {
                    payloads.add(new ProductPayload(po));
                }
            } else {
                // No explicit allowed products: empty list (no fallback)
                payloads = new List<ProductPayload>();
            }
            res.products = payloads;
            outputs.add(res);
        }

        return outputs;
    }
}