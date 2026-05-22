public with sharing class PricingAppProductService {
    @AuraEnabled(cacheable=true)
    public static List<ProductWrapper> getProducts() {
        // In production, replace this with data from product Object
        List<ProductWrapper> data = new List<ProductWrapper>{
            new ProductWrapper('01td0000001kapKAAQ','Single Panel Insert 2-Sided','CP44','Valpak',471.00),
            new ProductWrapper('01tPm000005t4g6IAA','Back Cover','CL-BCOVER','Clipp',422.00),
            new ProductWrapper('01tPm000005t4glIAA','Back Cover Digest','CL-BCOVERDIG','Clipp',408.00),
            new ProductWrapper('01tPm000005t4grIAA','Back Cover Specialty','CL-BCOVERSP','Clipp',477.00),
            new ProductWrapper('01tPm000005t4g4IAA','Front Cover','CL-FCOVER','Clipp',321.00),
            new ProductWrapper('01tPm000005t4gmIAA','Front Cover Digest','CL-FCOVERDIG','Clipp',271.00),
            new ProductWrapper('01tPm000005t4gnIAA','Front Cover Specialty','CL-FCOVERSP','Clipp',463.00),
            new ProductWrapper('01tPm000005t4g5IAA','Full Page','CL-FP','Clipp',108.00),
            new ProductWrapper('01tPm000005t4ghIAA','Full Page Digest','CL-FPDIG','Clipp',466.00),
            new ProductWrapper('01tPm000005t4goIAA','Full Page Specialty','CL-FPSP','Clipp',328.00),
            new ProductWrapper('01tPm000005t4g9IAA','Half Page','CL-HHP','Clipp',410.00),
            new ProductWrapper('01tPm000005t4giIAA','Half Page Digest','CL-HHPDIG','Clipp',153.00),
            new ProductWrapper('01tPm000005t4gpIAA','Half Page Specialty','CL-HHPSP','Clipp',365.00),
            new ProductWrapper('01tPm000005t4gYIAQ','Third of Page (1/3)','CL-TOAP','Clipp',168.00),
            new ProductWrapper('01tPm000005t4gjIAA','Third of a Page (1/3) Digest','CL-TOAPDIG','Clipp',265.00),
            new ProductWrapper('01tPm000005t4gsIAA','Third of Page (1/3) Specialty','CL-TOAPSP','Clipp',321.00),
            new ProductWrapper('01tPm000005t4g8IAA','2 Page Spread','CL-2PS','Clipp',146.00),
            new ProductWrapper('01tPm000005t4gkIAA','2 Page Spread Digest','CL-2PSDIG','Clipp',415.00),
            new ProductWrapper('01tPm000005t4gqIAA','2 Page Spread Specialty','CL-2PSSP','Clipp',150.00),
            new ProductWrapper('01tPm000005t4gbIAA','ADvantage Connect','CL-SMARTDISP','Digital',407.00),
           
            new ProductWrapper('01td0000001kanYAAQ','2 Panel Flyer, 2-Sided','2FP44','Valpak',314.00),
           
            new ProductWrapper('01tPm000005t4gJIAQ','LDP-C Postcard','CL-LDPC','Clipp',264.00),
            new ProductWrapper('01tPm000005t4gWIAQ','LDP Digest Size','CL-LDPD','Clipp',358.00),
            new ProductWrapper('01tPm000005t4gKIAQ','LDP-V Postcard','CL-LDPV','Clipp',470.00),
            new ProductWrapper('01tPm000005t4gZIAQ','LDP-V Express Postcard','CL-LDPVE','Clipp',354.00),
          
            new ProductWrapper('01t0V000004oXwwQAE','PlusOne','DAP44-C','Valpak',426.00),
            new ProductWrapper('01tPm00000BA0d7IAD','Campaign Set Up Fee','Artwork_Initiation_Fee','Other',225.00)
          
        };
        return data;
    }

    public class ProductWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String sku;
        @AuraEnabled public String category;
        @AuraEnabled public Decimal basePrice;

        public ProductWrapper(String id,String name,String sku,String category,Decimal basePrice){
            this.id = id; this.name = name; this.sku = sku; this.category = category; this.basePrice = basePrice;
        }
    }
}