/**
 * Created by akantipu on 10/18/2019.
 */

    global with sharing class CPQ_Callback implements SBQQ.CalculateCallback {
        global void callback(String quoteJSON){
            system.debug('CPQ Call Back:' + quoteJSON);
            SBQQ.ServiceRouter.save('SBQQ.QuoteAPI.QuoteSaver', quoteJSON);
        }
    }