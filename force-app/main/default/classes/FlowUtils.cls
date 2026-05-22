public with sharing class FlowUtils {
    
  public class Request {
    @InvocableVariable public List<sObject> records;
    @InvocableVariable public Integer index; // 0-based
  }

  public class Response {
    @InvocableVariable public sObject record;
  }

  @InvocableMethod(label='Get Record at Index' description='Returns record of input index value.')
  public static List<Response> getByIndex(List<Request> requests) {
    List<Response> results = new List<Response>();
    for(Request r : requests) {
      Response res = new Response();
      if(r.records != null && r.index != null 
         && r.index >= 0 && r.index < r.records.size()) {
        res.record = r.records[r.index];
      }
      results.add(res);
    }
    return results;
  }
}