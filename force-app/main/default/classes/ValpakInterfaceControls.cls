public class ValpakInterfaceControls {
    @InvocableMethod(label='Get Interface Status' description='Returns the Status of the Interface.' category='Other')
    public static List<Boolean> getInterfaceisActive(List<String> IntfKey) {
        List<Boolean> retSts = new List<Boolean>();
        retSts.add( Util.getInterfaceisActive(IntfKey[0]) );
        return retSts;
    }
}