public with sharing class AgentForceCustomController {
    @AuraEnabled(cacheable=false)
    public static String getAccountSummary(String recordId) {
        system.debug('getAccountSummary:' + recordId);
        try {
           ConnectApi.EinsteinPromptTemplateGenerationsInput promptGenerationsInput = new ConnectApi.EinsteinPromptTemplateGenerationsInput();
            promptGenerationsInput.isPreview = false;

            // Build input map
            Map<String,ConnectApi.WrappedValue> valueMap = new Map<String,ConnectApi.WrappedValue>();

            Map<String, String> recipientEntityRecordIdMap = new Map<String, String>();
            recipientEntityRecordIdMap.put('id', recordId);

            ConnectApi.WrappedValue recipientEntityWrappedValue = new ConnectApi.WrappedValue();
            recipientEntityWrappedValue.value = recipientEntityRecordIdMap;

            valueMap.put('Input:Account', recipientEntityWrappedValue);

            promptGenerationsInput.inputParams = valueMap;

            // Set additional configuration values
            promptGenerationsInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
            promptGenerationsInput.additionalConfig.applicationName = 'PromptTemplateGenerationsInvocable';

            // Call the service
            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation generationsOutput = 
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate('einstein_gpt__summarizeAccountDefault', promptGenerationsInput);

            // Consume response
            //System.debug('Prompt Testing: ' + generationsOutput.prompt);
            
            System.debug('Prompt response: ' + generationsOutput.generations[0].text);
            return generationsOutput.generations[0].text;

        } catch (Exception e) {
            return 'Error: ' + e.getMessage();
        }
    }
}