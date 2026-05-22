/**
 * Created by austinturner on 2/20/18.
 */

public without sharing class CPQ_Utils {

    public class NoParentRecordIncludedException extends Exception {}

    /**
     * Given a list and a string property (of an ID field), return a set of the extracted ids
     * (Example: Given a list of contacts where prop='AccountId', return a set of the account Id's)
     * @param  items [description]
     * @param  prop  [description]
     * @return       [description]
     */
    public static Set<Id> getIdSetFromList(List<SObject> items, String prop) {
        Set<Id> ids = new Set<Id>();
        for(SObject obj : items) {
            try {
                if(prop.contains('.')) {
                    SObject currObj = obj;
                    List<String> fields = prop.split('\\.');
                    for(String field : fields) {
                        try {
                            currObj = (SObject)currObj.getSobject(field);
                        } catch (Exception ex) {
                            ids.add((Id)currObj.get(field));
                        }
                    }
                } else if (obj.get(prop) != null) {
                    ids.add((Id)obj.get(prop));
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        return ids;
    }

    /**
     * Given a list and a string property (of a String field), return a set of the extracted values
     * (Example: Given a list of contacts where prop='FirstName', return a set of the contacts first name)
     * @param  items [description]
     * @param  prop  [description]
     * @return       [description]
     */
    public static Set<String> getStringSetFromList(List<SObject> items, String prop) {
        Set<String> strings = new Set<String>();
        for(SObject obj : items) {
            try {
                if(prop.contains('.')) {
                    SObject currObj = obj;
                    List<String> fields = prop.split('\\.');
                    for(String field : fields) {
                        try {
                            currObj = (SObject)currObj.getSobject(field);
                        } catch (Exception ex) {
                            strings.add((String)currObj.get(field));
                        }
                    }
                } else if (obj.get(prop) != null) {
                    strings.add((String)obj.get(prop));
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        return strings;
    }

    /**
     * Build a map from two proprties on a list of objects
     * Example: Given a list of Opportunites, passing in prop1='Id', prop2='AccountId', get a map back with the opp id to the account id
     * @param  items [description]
     * @param  prop1 [description]
     * @param  prop2 [description]
     * @return       [description]
     */
    public static Map<String, String> getMapFromSObjectListProp(List<SObject> items, String prop1, String prop2) {
        Map<String, String> propToPropMap = new Map<String, String>();
        for(SObject obj : items) {
            try {
                if(obj.get(prop1) != null && obj.get(prop2) != null) {
                    propToPropMap.put((String)obj.get(prop1), (String)obj.get(prop2));
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        return propToPropMap;
    }

    /**
     * Group a list of SObjects by any field on the SObject.
     *
     * Example:
     * 	200 usage records are provided, group them by usage summary
     *  usageSummaryId => [usage1, usage2]
     *
     * @param  items [description]
     * @param  prop1 [description]
     * @param  prop2 [description]
     * @return       [description]
     */
//    public static Map<String, List<SObject>> getMapWithListFromSObjectListPropAny(List<SObject> items, String prop1) {
//        Map<String, List<SObject>> propToPropMap = new Map<String, List<SObject>>();
//        for(SObject obj : items) {
//            try {
//                if(obj.get(prop1) != null) {
//                    if(!propToPropMap.containsKey((String)obj.get(prop1))) {
//                        propToPropMap.put((String)obj.get(prop1), new List<SObject>());
//                    }
//                    propToPropMap.get((String)obj.get(prop1)).add(obj);
//
//                } else {
//                    System.debug(prop1 + ' is null, ignoring record: ' + obj);
//                }
//            } catch (Exception ex) {
//                System.debug('Error processing record, ignoring ' + ex.getMessage() + ex.getStackTraceString());
//            }
//        }
//        return propToPropMap;
//    }
    
    public static Map<String, List<SObject>> getMapWithListFromSObjectListPropAny(List<SObject> items, String prop) {
        Map<String, List<SObject>> propToPropMap = new Map<String, List<SObject>>();
        for(SObject obj : items) {
            try {
                SObject baseObj = obj;
                SObject tempObj = obj; // if field has a "." this holds the nested objects until fields is reached
                String currProp = prop;
                // If provided field is using dot notation, get nested object and field
                if(prop.contains('.')) {
                    List<String> fields = prop.split('\\.');
                    for(String field : fields) {
                        try {
                            tempObj = (SObject)tempObj.getSobject(field);
                        } catch (Exception ex) {
                            currProp = field;
                        }
                    }
                }

                if(tempObj.get(currProp) != null) {
                    if(!propToPropMap.containsKey((String)tempObj.get(currProp))) {
                        propToPropMap.put((String)tempObj.get(currProp), new List<SObject>());
                    }
                    propToPropMap.get((String)tempObj.get(currProp)).add(baseObj);

                } else {
                    System.debug(currProp + ' is null, ignoring record: ' + baseObj);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getMessage() + ex.getStackTraceString());
            }
        }
        return propToPropMap;
    }


    /**
     * Get a map from two props. prop1 must be a string, prop2 can be any data type
     * @param  items [description]
     * @param  prop1 [description]
     * @param  prop2 [description]
     * @return       [description]
     */
    public static Map<String, Object> getMapFromSObjectListPropAny(List<SObject> items, String prop1, String prop2) {
        Map<String, Object> propToPropMap = new Map<String, Object>();
        for(SObject obj : items) {
            try {
                if(obj.get(prop1) != null && obj.get(prop2) != null) {
                    propToPropMap.put((String)obj.get(prop1), obj.get(prop2));
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getMessage() + ex.getStackTraceString());
            }
        }
        return propToPropMap;
    }

    /**
     * Build map based on any property from records
     * If the prop is null, then it will be ignored
     * If multiple records have the same value, then they will be overwritten with last occurrence
     * @param  items [description]
     * @param  prop  [description]
     * @return       [description]
     */
    public static Map<String, SObject> getMapByProp(List<SObject> items, String prop) {
        Map<String, SObject> propToSObjMap = new Map<String, SObject>();
        for(SObject obj : items) {
            try {
                if(obj.get(prop) != null) {
                    propToSObjMap.put((String)obj.get(prop), obj);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getMessage() + ex.getStackTraceString());
            }
        }
        return propToSObjMap;
    }

    /**
     * Determine if a specific fields were modified in a list of objects
     * @param  items       [description]
     * @param  oldItemsMap [description]
     * @param  fields      [description]
     * @return             [description]
     */
    public static List<SObject> findRecsWithChangedValues(List<SObject> items, Map<Id, SObject> oldItemsMap, String field) {
        return findRecsWithChangedValues(items, oldItemsMap, new List<String>{field});
    }
    public static List<SObject> findRecsWithChangedValues(List<SObject> items, Map<Id, SObject> oldItemsMap, List<String> fields) {
        List<SObject> changedObjects = new List<SObject>();
        for(SObject obj : items) {
            for(String field : fields) {
                try {
                    Object newObjValue = obj.get(field);
                    Object oldObjValue = oldItemsMap.get((Id)obj.get('Id')).get(field);
                    if(newObjValue != oldObjValue) {
                        changedObjects.add(obj);
                        break; // do not need to continue checking for this record
                    }
                } catch (Exception ex) {
                    System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
                }
            }

        }
        return changedObjects;
    }

    /**
     * Given a newList and oldMap, return a list of objects where the specified field equalies the expectedNewValue AND the old
     * record field does not equal expectedNewValue
     * @param  items            List of new records
     * @param  oldItemsMap      Map of old records
     * @param  field            The field on the SObject to check
     * @param  expectedNewValue The value that is desired on the new records. IF the value on the new record equals this value, then the old record is checked
     *                          to see if the value is set differently
     * @return                  List of eligible objects, or an empy list
     */
    public static List<SObject> findRecsWithChangedValues(List<SObject> items, Map<Id, SObject> oldItemsMap, String field, Object expectedNewValue) {
        List<SObject> changedObjects = new List<SObject>();
        for(SObject obj : items) {
            try {
                Object newObjValue = obj.get(field);
                if(newObjValue == expectedNewValue) {
                    Object oldObjValue = oldItemsMap.get((Id)obj.get('Id')).get(field);
                    if(newObjValue != oldObjValue) {
                        changedObjects.add(obj);
                    }
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        return changedObjects;
    }

    /**
     * Given a newList and oldMap, return the records that have a matching old value and new value.
     * This use-case is used when we only want to match records that had a specific value to begin with where the field was changed to another specified value
     * Example: Status changed from "Draft" to "Cancelled"
     * @param  items            List of new records
     * @param  oldItemsMap      Map of old records
     * @param  field            The field on the SObject to check
     * @param  oldValue         Old value of the record that the value should had to be considered to be returned
     * @param  expectedNewValue Value that the record should have to be returned
     * @return                  List of eligible objects, or an empy list
     */
    public static List<SObject> findRecsWithChangedValues(List<SObject> items, Map<Id, SObject> oldItemsMap, String field, Object oldValue, Object expectedNewValue) {
        List<SObject> changedObjects = new List<SObject>();
        for(SObject obj : items) {
            try {
                Object newObjValue = obj.get(field);
                Object oldObjValue = oldItemsMap.get((Id)obj.get('Id')).get(field);
                if(oldObjValue == oldValue && newObjValue == expectedNewValue) {
                    changedObjects.add(obj);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        return changedObjects;
    }

    public static List<SObject> findRecsWithMatchingValue(List<SObject> items, String field, Object expectedValue) {
        List<SObject> matchedObjects = new List<SObject>();
        for(SObject obj : items) {
            try {
                if(obj.get(field) == expectedValue) {
                    matchedObjects.add(obj);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getMessage());
                System.debug(ex.getStackTraceString());
            }
        }
        return matchedObjects;
    }

    public static List<SObject> findRecsWithNonMatchingValue(List<SObject> items, String field, Object expectedValue) {
        List<SObject> matchedObjects = new List<SObject>();
        for(SObject obj : items) {
            try {
                if(obj.get(field) != expectedValue) {
                    matchedObjects.add(obj);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        return matchedObjects;
    }

    /** Generic find by Id **/
    public static List<SObject> GetSObjectById(List<SObject> sobjects, Id targetId){
        List<SObject> results = new List<SObject>();
        for(SObject so : sobjects){
            if(so.Id == targetId){
                results.add(so);
            }
        }
        
        return results;
    }
    
    public static Date getEarliestDate(List<SObject> items, String field) {
        return getEarliestDate(items, field, Date.today());
    }
    public static Date getEarliestDate(List<SObject> items, String field, Date defaultIfNull) {
        Date outputDate;
        for(SObject obj : items) {
            try {
                if(outputDate == null || outputDate > (Date) obj.get(field)) {
                    outputDate = (Date)obj.get(field);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        outputDate = outputDate != null ? outputDate : defaultIfNull;
        return outputDate;
    }
    public static Date getLatestDate(List<SObject> items, String field) {
        return getLatestDate(items, field, Date.today());
    }
    public static Date getLatestDate(List<SObject> items, String field, Date defaultIfNull) {
        Date outputDate;
        for(SObject obj : items) {
            try {
                if(outputDate == null || outputDate < (Date) obj.get(field)) {
                    outputDate = (Date)obj.get(field);
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }
        outputDate = outputDate != null ? outputDate : defaultIfNull;
        return outputDate;
    }

    /**
     * Find a record where a date is between a start/end date on a given record
     * This method is useful to find a record that exists within some defined range of another set of records
     *
     * @param items
     * @param valueToCompare Date to compare against, usually obtained from a record
     * @param startDateField Field containing a start date
     * @param endDateField field containing an end date
     * @param isInclusive [*optional] Defaults = true. IF true, this uses <= and >= instead of < and >
     *
     * @return
     */
    public static SObject findRecWithDateBetween(List<SObject> items, Date valueToCompare, String startDateField, String endDateField) {
        return findRecWithDateBetween(items, valueToCompare, startDateField, endDateField, true);
    }
    public static SObject findRecWithDateBetween(List<SObject> items, Date valueToCompare, String startDateField, String endDateField, Boolean isInclusive) {
        for(SObject obj : items) {
            try {
                if(isInclusive) {
                    if(valueToCompare >= (Date) obj.get(startDateField) && valueToCompare <= (Date) obj.get(endDateField)) {
                        return obj;
                    }
                } else {
                    if(valueToCompare > (Date) obj.get(startDateField) && valueToCompare < (Date) obj.get(endDateField)) {
                        return obj;
                    }
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getMessage());
                System.debug(ex.getStackTraceString());
            }
        }
        return null;
    }

    public static Map<Id, List<SObject>> groupByTopLevelBundle(List<SObject> items, String bundleField) {
        Map<Id, List<SObject>> output = new Map<Id, List<SObject>>();
        Map<Id, Id> temp = new Map<Id, Id>();

        // Get top level bundle and create map of records and their parents
        for(SObject obj : items) {
            try {
                if(obj.get(bundleField) == null) {
                    output.put((Id) obj.get('Id'), new List<SObject>{obj});
                } else {
                    temp.put((Id) obj.get('Id'), (Id) obj.get(bundleField));
                }
            } catch (Exception ex) {
                System.debug('Error processing record, ignoring ' + ex.getStackTraceString());
            }
        }

        for(SObject obj : items) {
            // skip parent items
            if(output.containsKey((Id) obj.get('Id'))) {
                continue;
            }

            Boolean foundTopMostParent = false;
            Id currParent = (Id) obj.get(bundleField);

            // keep looking up through parent/grandparents until we find the topMost grandparent
            while(!foundTopMostParent) {
                if(output.containsKey(currParent)) {
                    output.get(currParent).add(obj);
                    foundTopMostParent = true;
                } else {
                    currParent = temp.get((Id) obj.get(bundleField));
                    if(currParent == null) {
                        throw new NoParentRecordIncludedException('Parent record not included in dataset');
                    }
                }
            }
        }

        return output;
    }

    /**
     * Format a date using the format options offered with a Datetime
     * Format options: https://docs.oracle.com/javase/7/docs/api/java/text/SimpleDateFormat.html
     *
     * @param d
     * @param format
     *
     * @return
     */
    public static String formatDate(Date d, String format) {
        if(d == null) { return null; }
        return DateTime.newInstance(d, Time.newInstance(1, 0, 0, 0)).format(format);
    }

    /** Query sobject */
    public static List<SObject> queryAllSObjectFields(String objName, String additionalParentObjFields, String whereClause){
        String soql = 'SELECT ' + getAllFieldsForSObjAsStr(objName) + additionalParentObjFields + + ' FROM ' + objName + ' ' + whereClause;
        System.debug(soql);
        return Database.query(soql);
    }

    /** Query sobject with subquery */
    public static List<sObject> queryRecordsAndChildrenFromIdsAndNames(Set<Id> recordIds, String parentObjName, String additionalParentObjFields, String childObjName,
        String additionalChildObjFields, String childObjRelationshipName, String whereClause) {
        Set<Id> idSet = recordIds;
        String soql = 'SELECT ' + getAllFieldsForSObjAsStr(parentObjName) + additionalParentObjFields + ', (SELECT ' + getAllFieldsForSObjAsStr(childObjName) + additionalChildObjFields + ' FROM ' + childObjRelationshipName + ') FROM ' + parentObjName + ' ' + whereClause;
        System.debug(soql);
        return Database.query(soql);
    }


    /** Get all fields for an sobject as a list - helpful for dynamic SOQL */
    public static List<String> getAllFieldsForSobj(String sobjectName) {
        List<String> allFields = new List<String>(Schema.getGlobalDescribe().get(sobjectName).getDescribe().fields.getMap().keySet());
        return allFields;
    }

    /** Get comma delimited string list of all sobject fields */
    public static String getAllFieldsForSObjAsStr(String sobjectName) {
        return String.join(getAllFieldsForSobj(sobjectName), ', ');
    }

    // Dynamic clone methods

    public static SObject clone(SObject source, SObject destination, List<String> fields) {
        for(String field : fields) {
            destination.put(field, source.get(field));
        }
        return destination;
    }

    public static List<String> getAllFieldsExceptBlacklist(String sobjectName, List<String> blackList, boolean excludeNonEditbleFields) {
        Map<String, Schema.SObjectField> allFields = Schema.getGlobalDescribe().get(sobjectName).getDescribe().fields.getMap();
        Set<string> fields = new Set<String>();

        for(Schema.SObjectField field : allFields.values()){
            Schema.DescribeFieldResult fieldDetails = field.getDescribe();

            if( fieldDetails.isCreateable() ){
                fields.add(fieldDetails.getName());
            }
        }

        for(String field : blackList) {
            if(fields.contains(field)) {
                fields.remove(field);
            }
        }
        return new List<String>(fields);
    }

    public static void CheckSaveResults(List<Database.SaveResult> saveResults, String saveIdentifier) {
        // Check results.
        for (Database.SaveResult result : saveResults) {
            if (!result.isSuccess()) {
                System.debug('Error: insert failed for ' + saveIdentifier + ': ' + result.getErrors()[0].getMessage() + '\n');
                throw new CustomException('Error on insert ' + saveIdentifier);
            }
        }
    }

    public class CustomException extends Exception{}

}