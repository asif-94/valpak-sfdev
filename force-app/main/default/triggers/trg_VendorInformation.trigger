trigger trg_VendorInformation on ZVP_Vendor_Information__c (before insert, after insert, before update, after update) {
    new VendorInformationTriggerHandler().run();
}