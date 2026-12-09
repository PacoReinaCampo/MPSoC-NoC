// uret (match 0x00200073, mask 0xffffffff)
require_extension(EXT_XN);
require_novirt();
const reg_t status = STATE.ustatus->read();
STATE.ustatus->write(set_field(status | MSTATUS_UPIE, MSTATUS_UIE, bool(status & MSTATUS_UPIE)));
set_pc_and_serialize(STATE.uepc->read());
p->set_privilege(PRV_U, false);
