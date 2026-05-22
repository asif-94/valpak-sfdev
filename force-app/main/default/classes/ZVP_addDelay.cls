public without sharing class ZVP_addDelay {

    @InvocableMethod(label='Add Delay (Seconds)' description='Add Number of Seconds Delay to Process')
        public static void execute (List<Requests> requestList) {
            Integer  delayMilliSeconds = requestList[0].numberofSecondsDelay * 1000;

            Util.wait(delayMilliSeconds);

        }

public class Requests {
    @InvocableVariable(label='Number of Seconds Delay' description='Number of Seconds Delay' required=true)
        public Integer numberofSecondsDelay;
}

}