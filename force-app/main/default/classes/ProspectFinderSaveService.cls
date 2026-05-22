public with sharing class ProspectFinderSaveService {

    @AuraEnabled
    public static void save(
        List<ProspectFinderService.ProspectDTO> prospects
    ) {

        List<Lead> inserts = new List<Lead>();
        List<Lead> updates = new List<Lead>();

        for (ProspectFinderService.ProspectDTO p : prospects) {

            Lead l = new Lead(
                Company = p.businessName,
                Website = p.website,
                Status = 'New'
            );

            if (p.existingLead && p.leadId != null) {
                l.Id = p.leadId;
                updates.add(l);
            } else {
                inserts.add(l);
            }
        }

        if (!inserts.isEmpty()) insert inserts;
        if (!updates.isEmpty()) update updates;
    }
}