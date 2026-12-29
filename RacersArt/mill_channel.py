"""Centre line shared by the mill stream, terrain and mountain exporters."""
import numpy as np

def channel_x(z):
    return float(np.interp(z, [-250,-231,-227,-219.5,-190,-159,-136,-114,-100,-88],
                              [104,104,101,96,96,101,98,104,102,94]))

def bed(x,z,y):
    if not -243 < z < -88:
        return y
    # Lower the relief below both mouths and the entire barrel of each drain.
    cut = min(1,max(0,(10-abs(x-channel_x(z)))/4),(-88-z)/6)
    return y - max(0,y-14)*cut

def clear_mouth(x,z):
    return -231<z<-183 and abs(z+208.46)>9 and abs(x-channel_x(z))<6.4
