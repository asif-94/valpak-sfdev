/**
 * Created by akantipu on 2/2/2020.
 */

public without sharing class ZVP_getsObjectRecord {

        @InvocableMethod(label='get Record' description='get Record w/o Sharing')
        public static List <Results> execute (List<Requests> requestList) {
            Id  inputId = requestList[0].inputId;
            System.debug('Input Id' + inputId);
            String soql = 'SELECT ' +  requestList[0].inputFieldNames
                        + ' FROM ' +
                        inputId.getSobjectType() +
                    + ' where ' + 'id = :inputId Limit 1';

            List<sObject> lstResults = Database.query(soql);
            system.debug('get record Results:' + lstResults);
            SObject outputMember =  lstResults[0];

            //Create a Results object to hold the return values
            Results response = new Results();

            //Add the return values to the Results object
            response.outputMember = outputMember;

            //Wrap the Results object in a List container
            //(an extra step added to allow this interface to also support bulkification)
            List<Results> responseWrapper= new List<Results>();
            responseWrapper.add(response);
            return responseWrapper;
        }


    public class Requests {
        @InvocableVariable(label='ID for the sObject Record' description='Input ID' required=true)
        public Id inputId;
        @InvocableVariable(label='comma sepearted field API Names ' description='Fields List' required=true)
        public String inputFieldNames;
    }

    public class Results {
        @InvocableVariable(label='Record for Output' description='sObject Output' required=false)
        public SObject outputMember;
    }

}