/**
 * Created by akantipu on 10/9/2019.
 */

    public class LaunchOrderQuauableProcess implements Queueable,Database.AllowsCallouts {
        List<ID> exoids = new List<ID>();

        public LaunchOrderQuauableProcess(List<Id> ids){
            this.exoids = ids ;
        }

        public void execute(QueueableContext context) {

            sfRest_LaunchOrder.ExternalOrder_Process_steps(exoids);

        }

    }