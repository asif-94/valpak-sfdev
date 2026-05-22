public with sharing class QuoteDistribution {
    @AuraEnabled
    public static String uploadDistributionData(Id recordId, List<List<String>> fileContents) {
        try {
            

            System.debug('Record Id: ' + recordId);
            System.debug('File Data: ' + fileContents);

            // Example: you can check the SObject type dynamically
            String sObjectType = recordId.getSObjectType().getDescribe().getName();
            System.debug('Processing for object: ' + sObjectType);
            Integer rowNumber = 0;
            for ( List<String> row : fileContents ) {
                System.debug('Row: ' + rowNumber + '->' + row);
                rowNumber++;
                Integer colNumber = 0;
                for (String cell : row) {
                    System.debug( colNumber + ': ' + cell);
                    colNumber++;
                }
            }
            // TODO: Add your business logic
            return 'File processed successfully for ' + sObjectType + ' ' + recordId;
        } catch (Exception e) {
            throw new AuraHandledException('Error processing file: ' + e.getMessage());
        }
    }
}