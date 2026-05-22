public without sharing class deleteRecords {

    //call from flows to delete records given a list of string Ids
    @InvocableMethod
    public static void deleteRecordsFromStringList(List<List<string>> stringIds){
		//remove duplicates
        set<string> dedupe = new set<string>();
        for(List<string> ls : stringIds){
        dedupe.addall(ls);
        }
        
        //convert strings to ids
        list<Id> idsToDel = new list<Id>();
        for(string s : dedupe){
            idsToDel.add(Id.valueOf(s));
        }        
        
        //delete records
        Database.delete(idsToDel);
    }
}