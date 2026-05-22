/**
 * Created by Adi K on 7/3/2020.
 */

public with sharing class vpDynProUtils {

    public vpDynProUtils() {

    }
    //=============== Read the Field from SObject =================//	
    public static Object getValuefromSObject(Sobject obj, String fld	){
        Object retVal;

        if ( fld.contains('.')){
            Sobject currentObj = obj;
            for ( String f: fld.split('\\.')){
                try {
                    currentObj = (SObject) currentObj.getSObject(f);
                } catch (Exception ex) {
                    retVal =  currentObj.get(f);
                }
            }
        }
        else {
            retVal =  obj.get(fld);
        }
        return retVal;
    }
    //=============== Read the Field from SObject =================//	
    public static Object AddUrltoSObjectVal(Sobject obj, String fld	){
        Object retVal;

        if ( fld.contains('.')){
            Sobject currentObj = obj;
            for ( String f: fld.split('\\.')){
                try {
                    currentObj = (SObject) currentObj.getSObject(f);
                } catch (Exception ex) {
                    if ( currentObj == null) return null;
                    retVal =  currentObj.get(f);
                    String sval = (String) retVal;
                    if (sval.contains('/') ) return retVal;
                    sval = '/' + sval;
                    currentObj.put(f,sval);
                    return (Object) sval;
                }
            }
        }
        else {
            retVal =  obj.get(fld);
        }
        return retVal;
    }
    //=============== Read the Field from SObject =================//	
    public static String getIdFieldNameForLookup(String fld	){
        String s = fld.left(fld.lastIndexOfIgnoreCase('.'));
        return s + '.ID';
    }
    
}