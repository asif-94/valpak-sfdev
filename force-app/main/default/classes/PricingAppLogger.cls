public with sharing class PricingAppLogger {

    @AuraEnabled
    public static void logPricingAppRender(String sessionId, String userId) {
        try {
            // Build an info log entry
            // Add tags via the LogEntryEventBuilder returned object
            Logger.info('Pricing app rendered: sessionId=' + sessionId)
                .addTag('PricingApp')
                .addTag('LWCRender')
                .addTag('User=' + userId);

            // Persist the log entries (flush buffered entries into Log__c & LogEntry__c)
            Logger.saveLog();
        } catch (Exception e) {
            // If logging itself fails, use debug
            System.debug('Nebula logging failure: ' + e.getMessage());
        }
    }
}